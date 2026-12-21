#!/usr/bin/env python3
"""Uploads a built place file to Roblox through the Open Cloud Assets API.

Reads the API key from the ROBLOX_API_KEY environment variable.
API guide: https://create.roblox.com/docs/cloud/guides/usage-place-publishing
"""

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

import repo

API = "https://apis.roblox.com/assets/v1"
PLACE_MAGIC = b"<roblox!"  # first bytes of every binary place file


class PublishError(Exception):
    pass


def read_place(path):
    """Reads a .rbxl file, refusing anything that is not a binary place."""
    try:
        data = Path(path).read_bytes()
    except FileNotFoundError:
        raise PublishError(f"{path} does not exist; build it with rojo first") from None
    if not data.startswith(PLACE_MAGIC):
        raise PublishError(f"{path} is not a binary Roblox place file")
    return data


def multipart(metadata, content):
    """Encodes the request, returning (content_type, body)."""
    boundary = uuid.uuid4().hex
    body = b"".join(
        [
            f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n\r\n'.encode(),
            json.dumps(metadata).encode(),
            f'\r\n--{boundary}\r\nContent-Disposition: form-data; name="fileContent"; filename="place.rbxl"\r\n'.encode(),
            b"Content-Type: application/octet-stream\r\n\r\n",
            content,
            f"\r\n--{boundary}--\r\n".encode(),
        ]
    )
    return f"multipart/form-data; boundary={boundary}", body


def call(request, api_key):
    request.add_header("x-api-key", api_key)
    try:
        with urllib.request.urlopen(request, timeout=120) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", "replace")[:500]
        raise PublishError(f"Roblox answered HTTP {error.code}: {detail}") from None
    except urllib.error.URLError as error:
        raise PublishError(f"could not reach Roblox: {error.reason}") from None


def publish(place_id, content, api_key, live=True, api=API, interval=3, timeout=300):
    """Uploads a place, waits for Roblox to process it and returns the new version number.

    The upload is never retried automatically, because a lost response could mean that
    the version was already created.
    """
    metadata = {"assetId": place_id, "assetType": "Place", "published": live}
    content_type, body = multipart(metadata, content)
    upload = urllib.request.Request(f"{api}/assets/{place_id}", data=body, method="PATCH")
    upload.add_header("Content-Type", content_type)
    operation = call(upload, api_key)

    deadline = time.monotonic() + timeout
    while not operation.get("done"):
        if time.monotonic() > deadline:
            raise PublishError("Roblox is still processing the upload; check the version history in Studio")
        time.sleep(interval)
        operation_id = operation["path"].rsplit("/", 1)[-1]
        operation = {**operation, **call(urllib.request.Request(f"{api}/operations/{operation_id}"), api_key)}
    if "error" in operation:
        raise PublishError(f"Roblox rejected the place: {operation['error'].get('message', operation['error'])}")
    return operation.get("response", {}).get("revisionId", "unknown")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("game", help="folder name under games/")
    parser.add_argument("place_file", help="binary .rbxl file built by rojo")
    parser.add_argument("--save-only", action="store_true", help="upload a version without making it live")
    args = parser.parse_args()

    try:
        problems = repo.check_repo().get(f"games/{args.game}")
        if args.game not in repo.game_slugs() or problems:
            raise PublishError(f"{args.game} is not ready to deploy: {'; '.join(problems or ['unknown game'])}")
        ids = repo.roblox_ids(repo.load_game(args.game))
        if ids is None:
            raise PublishError(f"games/{args.game}/game.json has no universeId and placeId")
        api_key = os.environ.get("ROBLOX_API_KEY", "").strip()
        if not api_key:
            raise PublishError("ROBLOX_API_KEY is not set")
        version = publish(ids[1], read_place(args.place_file), api_key, live=not args.save_only)
    except PublishError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    print(f"{args.game}: {'saved' if args.save_only else 'published'} version {version}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
