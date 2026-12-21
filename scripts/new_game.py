#!/usr/bin/env python3
"""Creates a new game from templates/game."""

import argparse
import json
import shutil
import sys
from pathlib import Path

import repo


def create(slug, name, root=repo.ROOT):
    if not repo.SLUG.match(slug):
        raise ValueError("the folder name must be lowercase kebab-case, such as my-game")
    if not name.strip():
        raise ValueError("the display name cannot be empty")
    target = Path(root) / "games" / slug
    if target.exists():
        raise ValueError(f"games/{slug} already exists")
    shutil.copytree(Path(root) / "templates" / "game", target)
    escaped = json.dumps(name, ensure_ascii=False)[1:-1]  # safe inside JSON and Luau strings
    for path in target.rglob("*"):
        if path.is_file():
            text = path.read_text(encoding="utf-8")
            display = name if path.suffix == ".md" else escaped
            path.write_text(text.replace("{{SLUG}}", slug).replace("{{NAME}}", display), encoding="utf-8")
    return target


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("slug", help="folder name, such as my-game")
    parser.add_argument("name", help="display name, such as 'My Game'")
    args = parser.parse_args()
    try:
        target = create(args.slug, args.name)
    except ValueError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    print(f"Created {target.relative_to(repo.ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
