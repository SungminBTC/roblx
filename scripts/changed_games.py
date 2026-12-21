#!/usr/bin/env python3
"""Prints a JSON list of the games to deploy, for use as a GitHub Actions matrix.

A game is selected when files that affect its place file changed between two commits.
Changes to shared packages or the toolchain select every game. Games that are not
linked to Roblox yet are skipped with a notice.
"""

import argparse
import json
import subprocess
import sys

import repo

SHARED = ("packages/", "rokit.toml")
NO_COMMIT = "0" * 40


def affects_build(path):
    parts = path.split("/")
    return not path.endswith(".md") and "tests" not in parts and "docs" not in parts


def select(changed, slugs):
    """Games affected by the changed paths. `None` means that everything may have changed."""
    if changed is None:
        return list(slugs)
    relevant = [path for path in changed if affects_build(path)]
    if any(path.startswith(SHARED) for path in relevant):
        return list(slugs)
    return [slug for slug in slugs if any(path.startswith(f"games/{slug}/") for path in relevant)]


def changed_paths(base, head):
    """Paths changed between two commits, or None when the base commit is unavailable."""
    if not base or base == NO_COMMIT:
        return None
    result = subprocess.run(
        ["git", "diff", "--name-only", base, head], cwd=repo.ROOT, capture_output=True, text=True
    )
    return result.stdout.splitlines() if result.returncode == 0 else None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", default="", help="commit before the push")
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--game", default="", help="select this game regardless of changes")
    args = parser.parse_args()

    slugs = repo.game_slugs()
    if args.game:
        if args.game not in slugs:
            parser.error(f"unknown game {args.game!r}; choose from {', '.join(slugs)}")
        selected = [args.game]
    else:
        selected = select(changed_paths(args.base, args.head), slugs)

    linked = [slug for slug in selected if repo.roblox_ids(repo.load_game(slug))]
    for slug in sorted(set(selected) - set(linked)):
        print(f"::notice::{slug} has no Roblox IDs in game.json, so it was not deployed", file=sys.stderr)
    print(json.dumps(linked))
    return 0


if __name__ == "__main__":
    sys.exit(main())
