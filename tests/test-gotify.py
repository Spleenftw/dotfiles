"""Check Rofi navigation and local toast delivery without contacting a server."""
from contextlib import redirect_stdout
import importlib.machinery
import importlib.util
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from unittest.mock import patch


BIN = Path(__file__).resolve().parents[1] / "home/.local/bin"
sys.path.insert(0, str(BIN))
loader = importlib.machinery.SourceFileLoader("gotify", str(BIN / "dotfiles-gotify"))
gotify = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
loader.exec_module(gotify)


def item(number, channel=1):
    return {"id": number, "appid": channel, "title": "Backup <daily>",
            "date": "2026-01-02T03:04:00Z", "message": "Line & detail\n" * 12}


class GotifyTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.config = Path(directory.name)
        self.account = {"server": "https://example.org", "token": "fixture", "seen": 0}
        self.records = [item(2), item(1, 2)]
        self.session = self.config / "menu.json"
        for key, value in (("CONFIG", self.config), ("ACCOUNT", self.config / "account.json"),
                           ("messages", self.messages)):
            self.enterContext(patch.object(gotify, key, value))

    def messages(self, account, channel=None, since=0, limit=30):
        matches = [row for row in self.records if (channel is None or row["appid"] == channel)
                   and (not since or row["id"] < since)]
        return matches[:limit], matches[limit - 1]["id"] if len(matches) > limit else 0

    def step(self, key="", event="1"):
        output = io.StringIO()
        with patch.dict(os.environ, {"ROFI_RETV": event, "ROFI_INFO": key}), redirect_stdout(output):
            gotify.rofi_step(self.account, self.session)
        return output.getvalue()

    def test_return_to_exact_row_and_toggle(self):
        self.session.write_text(json.dumps({"apps": {"1": "Backups", "2": "Other"},
                                            "stack": [{"view": "channels"}]}))
        self.step("channel:1")
        page = self.step("message:0")
        self.assertIn("Backup &lt;daily&gt;", page)
        self.assertIn("Line &amp; detail&#10;", page)
        self.assertIn("1/2", page)
        self.assertIn("2/2", self.step("forward"))
        self.assertIn(gotify.DISABLE, self.step("enable:1"))
        returned = self.step(event="10")
        self.assertIn("new-selection\x1f1", returned)
        self.assertIn(gotify.DISABLE, returned)
        self.assertIn(gotify.ENABLE, self.step("mute:1"))
        self.assertIn("Gotify · Canaux", self.step(event="10"))
        self.assertEqual("", self.step(event="10"))

    def test_opt_in_retry_mute_and_reenable(self):
        with patch.object(gotify, "notify_channel") as send:
            gotify.status(self.account)
            gotify.set_toasts(self.account, 1, "Backups", True)
            self.records.insert(0, item(3, 2))
            gotify.status(self.account)
            send.assert_not_called()
            self.records.insert(0, item(4))
            gotify.open_list(self.account, None)
            send.side_effect = RuntimeError("daemon unavailable")
            self.assertIn("Échec", gotify.status(self.account)[2])
            send.side_effect = None
            gotify.status(self.account)
            gotify.status(self.account)
            self.assertEqual(send.call_count, 2)
            self.assertEqual([entry["id"] for entry in send.call_args.args[1]], [4])
            gotify.set_toasts(self.account, 1, "Backups", False)
            self.records.insert(0, item(5))
            gotify.status(self.account)
            gotify.set_toasts(self.account, 1, "Backups", True)
            gotify.status(self.account)
            self.assertEqual(send.call_count, 2)
            self.assertFalse(gotify.toast_channels({**self.account, "token": "other-account"}))

    def test_two_bar_instances_and_burst(self):
        gotify.set_toasts(self.account, 1, "Backups", True)
        self.records = [item(i) for i in range(15, 0, -1)]
        barrier = threading.Barrier(2)
        original = gotify.toast_channels

        def snapshot(account):
            channels = original(account)
            barrier.wait(timeout=3)
            return channels

        with patch.object(gotify, "toast_channels", snapshot), patch.object(gotify, "notify_channel") as send:
            with ThreadPoolExecutor(2) as workers:
                list(workers.map(lambda _: gotify.status(self.account), range(2)))
            send.assert_called_once()
            name, batch, more = send.call_args.args
            self.assertEqual((name, len(batch), more), ("Backups", 6, True))


if __name__ == "__main__":
    unittest.main()
