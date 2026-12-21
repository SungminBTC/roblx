"""Tests for the repository scripts. Run: python3 -m unittest discover -s scripts/tests"""

import json
import shutil
import sys
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import changed_games
import new_game
import publish
import repo


class RepositoryTest(unittest.TestCase):
    def test_this_repository_is_valid(self):
        self.assertEqual(repo.check_repo(), {})


class ScaffoldTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root)
        for name in ("templates", "packages"):
            shutil.copytree(repo.ROOT / name, self.root / name)

    def edit(self, slug, **changes):
        path = self.root / "games" / slug / "game.json"
        path.write_text(json.dumps({**json.loads(path.read_text()), **changes}))

    def test_a_new_game_is_valid(self):
        target = new_game.create("my-game", 'My "Best" Game', self.root)
        self.assertEqual(repo.check_repo(self.root), {})
        self.assertEqual(repo.load_game("my-game", self.root)["name"], 'My "Best" Game')
        for path in target.rglob("*"):
            if path.is_file():
                self.assertNotIn("{{", path.read_text(encoding="utf-8"), path)

    def test_bad_or_duplicate_names_are_rejected(self):
        new_game.create("my-game", "My Game", self.root)
        for slug in ("my-game", "My Game", "../escape", ""):
            with self.assertRaises(ValueError):
                new_game.create(slug, "Name", self.root)

    def test_incomplete_ids_and_versions_are_reported(self):
        new_game.create("my-game", "My Game", self.root)
        self.edit("my-game", version="1.0", roblox={"universeId": 5, "placeId": None})
        problems = " ".join(repo.check_repo(self.root)["games/my-game"])
        self.assertIn("version", problems)
        self.assertIn("both", problems)

    def test_two_games_cannot_share_a_place(self):
        for slug in ("one", "two"):
            new_game.create(slug, slug, self.root)
            self.edit(slug, roblox={"universeId": 5, "placeId": 9})
        self.assertIn("already used by one", repo.check_repo(self.root)["games/two"][0])


class ChangedGamesTest(unittest.TestCase):
    slugs = ["alpha", "beta"]

    def test_selects_only_the_game_that_changed(self):
        self.assertEqual(changed_games.select(["games/beta/src/a.luau"], self.slugs), ["beta"])

    def test_shared_code_and_tools_select_every_game(self):
        self.assertEqual(changed_games.select(["packages/common/src/A.luau"], self.slugs), self.slugs)
        self.assertEqual(changed_games.select(["rokit.toml"], self.slugs), self.slugs)

    def test_docs_and_tests_do_not_deploy(self):
        paths = ["README.md", "games/alpha/README.md", "games/alpha/tests/a.spec.luau", "packages/common/tests/a.luau"]
        self.assertEqual(changed_games.select(paths, self.slugs), [])

    def test_an_unknown_base_selects_every_game(self):
        self.assertIsNone(changed_games.changed_paths(changed_games.NO_COMMIT, "HEAD"))
        self.assertEqual(changed_games.select(None, self.slugs), self.slugs)


class PublishTest(unittest.TestCase):
    """Runs the uploader against a local stand-in for the Roblox API."""

    def serve(self, upload, polls):
        requests, polls = [], list(polls)

        class Handler(BaseHTTPRequestHandler):
            def reply(self, status, body):
                self.send_response(status)
                self.end_headers()
                self.wfile.write(json.dumps(body).encode())

            def do_PATCH(self):
                body = self.rfile.read(int(self.headers["Content-Length"]))
                requests.append((self.path, self.headers, body))
                self.reply(*upload)

            def do_GET(self):
                requests.append((self.path, self.headers, b""))
                self.reply(*polls.pop(0))

            def log_message(self, *_):
                pass

        server = HTTPServer(("127.0.0.1", 0), Handler)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        return f"http://127.0.0.1:{server.server_port}", requests

    def publish(self, api, **options):
        return publish.publish(42, b"<roblox!data", "test-key", api=api, interval=0, **options)

    def test_uploads_then_waits_for_the_version(self):
        done = {"done": True, "response": {"revisionId": "7"}}
        api, requests = self.serve((200, {"path": "operations/abc"}), [(200, {"done": False}), (200, done)])
        self.assertEqual(self.publish(api), "7")
        path, headers, body = requests[0]
        self.assertEqual(path, "/assets/42")
        self.assertEqual(headers["x-api-key"], "test-key")
        self.assertIn(b'{"assetId": 42, "assetType": "Place", "published": true}', body)
        self.assertIn(b"<roblox!data", body)
        self.assertEqual([request[0] for request in requests[1:]], ["/operations/abc"] * 2)

    def test_save_only_does_not_go_live(self):
        api, requests = self.serve((200, {"done": True, "response": {}}), [])
        self.publish(api, live=False)
        self.assertIn(b'"published": false', requests[0][2])

    def test_http_errors_are_reported_without_retrying(self):
        api, requests = self.serve((403, {"message": "missing scope"}), [])
        with self.assertRaisesRegex(publish.PublishError, "403.*missing scope"):
            self.publish(api)
        self.assertEqual(len(requests), 1)

    def test_a_failed_operation_is_an_error(self):
        failed = {"done": True, "error": {"code": 3, "message": "bad file"}}
        api, _ = self.serve((200, {"path": "operations/abc"}), [(200, failed)])
        with self.assertRaisesRegex(publish.PublishError, "bad file"):
            self.publish(api)

    def test_gives_up_when_processing_never_ends(self):
        api, _ = self.serve((200, {"path": "operations/abc"}), [(200, {"done": False})] * 50)
        with self.assertRaisesRegex(publish.PublishError, "still processing"):
            self.publish(api, timeout=0)

    def test_only_binary_places_are_accepted(self):
        with tempfile.NamedTemporaryFile(suffix=".rbxl") as file:
            file.write(b"<html>not a place</html>")
            file.flush()
            with self.assertRaises(publish.PublishError):
                publish.read_place(file.name)


if __name__ == "__main__":
    unittest.main()
