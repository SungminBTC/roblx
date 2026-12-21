"""Shared helpers for finding and checking the games in this repository."""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SLUG = re.compile(r"^[a-z][a-z0-9]*(-[a-z0-9]+)*$")
VERSION = re.compile(r"^\d+\.\d+\.\d+$")


def game_slugs(root=ROOT):
    games = Path(root) / "games"
    return sorted(p.name for p in games.iterdir() if p.is_dir()) if games.is_dir() else []


def load_game(slug, root=ROOT):
    return json.loads((Path(root) / "games" / slug / "game.json").read_text(encoding="utf-8"))


def roblox_ids(game):
    """Returns (universe_id, place_id), or None until the game has been linked to Roblox."""
    ids = game.get("roblox", {})
    universe, place = ids.get("universeId"), ids.get("placeId")
    return (universe, place) if universe and place else None


def _is_id(value):
    return value is None or (isinstance(value, int) and not isinstance(value, bool) and value > 0)


def _project_paths(node):
    for key, value in node.items():
        if key == "$path":
            yield value
        elif isinstance(value, dict):
            yield from _project_paths(value)


def check_project(directory):
    """Problems with a directory's Rojo project file."""
    path = directory / "default.project.json"
    try:
        project = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return ["default.project.json is missing"]
    except json.JSONDecodeError as error:
        return [f"default.project.json is not valid JSON: {error}"]
    problems = []
    if project.get("tree", {}).get("$className") != "DataModel":
        problems.append("the project tree must be a DataModel so it builds a complete place")
    for relative in _project_paths(project.get("tree", {})):
        if not (directory / relative).exists():
            problems.append(f"default.project.json points to a missing path: {relative}")
    return problems


def check_game(slug, root=ROOT):
    """Every problem that would stop a game from building or deploying."""
    directory = Path(root) / "games" / slug
    problems = []
    if not SLUG.match(slug):
        problems.append("the folder name must be lowercase kebab-case, such as my-game")
    try:
        game = load_game(slug, root)
    except FileNotFoundError:
        problems.append("game.json is missing")
    except json.JSONDecodeError as error:
        problems.append(f"game.json is not valid JSON: {error}")
    else:
        ids = game.get("roblox", {})
        universe, place = ids.get("universeId"), ids.get("placeId")
        if not game.get("name"):
            problems.append("game.json needs a name")
        if not VERSION.match(str(game.get("version", ""))):
            problems.append("game.json needs a version such as 1.0.0")
        if not _is_id(universe) or not _is_id(place):
            problems.append("universeId and placeId must be positive integers or null")
        elif (universe is None) != (place is None):
            problems.append("set both universeId and placeId, or neither")
    problems += check_project(directory)
    if not (directory / "README.md").exists():
        problems.append("README.md is missing")
    if not list(directory.glob("tests/*.spec.luau")):
        problems.append("at least one tests/*.spec.luau file is required")
    return problems


def check_repo(root=ROOT):
    """Maps each failing game or package to its problems."""
    found = {f"games/{slug}": check_game(slug, root) for slug in game_slugs(root)}
    seen = {}
    for slug in game_slugs(root):
        try:
            ids = roblox_ids(load_game(slug, root))
        except (OSError, ValueError):
            continue
        if ids and ids[1] in seen:
            found[f"games/{slug}"].append(f"placeId is already used by {seen[ids[1]]}; a deploy would overwrite it")
        elif ids:
            seen[ids[1]] = slug
    packages = Path(root) / "packages"
    for package in sorted(packages.iterdir()) if packages.is_dir() else []:
        if package.is_dir():
            found[f"packages/{package.name}"] = check_project(package)
    return {name: problems for name, problems in found.items() if problems}
