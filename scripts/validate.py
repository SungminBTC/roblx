#!/usr/bin/env python3
"""Checks that every game and package is complete and safe to deploy."""

import sys

import repo


def main():
    failures = repo.check_repo()
    for name, problems in failures.items():
        for problem in problems:
            print(f"{name}: {problem}", file=sys.stderr)
    if failures:
        return 1
    print(f"OK: {', '.join(repo.game_slugs()) or 'no games yet'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
