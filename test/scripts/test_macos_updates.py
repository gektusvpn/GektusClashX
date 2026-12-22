"""Exercise feed ordering and publication using only a temporary local remote."""
import base64
import io
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile
import unittest

from tools.macos.appcast import ARCHES, BUNDLE_ID, NS, make_feed

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tools/macos/feeds.sh"
SIG = base64.b64encode(bytes(range(64))).decode()


def serialized(tree):
    output = io.BytesIO()
    tree.write(output, encoding="utf-8")
    output.seek(0)
    return output


class MacUpdateTest(unittest.TestCase):
    def test_metadata_matches_app(self):
        info = plistlib.loads((ROOT / "macos/Runner/Info.plist").read_bytes())
        self.assertTrue(info["SUVerifyUpdateBeforeExtraction"])
        self.assertTrue(info["SURequireSignedFeed"])
        self.assertTrue(info["SURequireFeedBundleIdentifier"])
        self.assertEqual(len(base64.b64decode(info["SUPublicEDKey"], validate=True)), 32)
        self.assertEqual(info["SUScheduledCheckInterval"], 86400)
        for arch in ARCHES:
            channel = make_feed(arch, "v1.0.0-pre.2", 33, 100, SIG).find("channel")
            self.assertEqual(channel.findtext(f"{{{NS}}}bundleIdentifier"), BUNDLE_ID)
            item = channel.find("item")
            self.assertEqual(item.findtext(f"{{{NS}}}channel"), "testing")
            self.assertEqual(item.findtext(f"{{{NS}}}version"), "33")
            self.assertEqual(item.findtext(f"{{{NS}}}minimumSystemVersion"), "12.0")
            enclosure = item.find("enclosure").attrib
            self.assertEqual(enclosure[f"{{{NS}}}edSignature"], SIG)
            self.assertEqual(enclosure["length"], "100")
            self.assertTrue(enclosure["url"].endswith(f"/v1.0.0-pre.2/GektusClashX-macos-{arch}.dmg"))

    def test_preview_keeps_stable_and_stable_supersedes_preview(self):
        feed = None
        for number, version in enumerate(["0.9.0", "1.0.0-pre.2", "1.0.0-pre.10", "1.0.0"], 1):
            tree = make_feed("arm64", "v" + version, number, 100, SIG, feed)
            versions = [item.findtext(f"{{{NS}}}shortVersionString")
                        for item in tree.findall("channel/item")]
            self.assertEqual(versions, [version, "0.9.0"] if "-pre" in version else [version])
            feed = serialized(tree)

    def test_reject_invalid_metadata(self):
        first = make_feed("arm64", "v1.0.0", 10, 100, SIG)
        for arch, tag, build, signature in [
            ("arm64", "v1.0.1", 10, SIG),
            ("arm64", "v1.0.0-pre.3", 11, SIG),
            ("amd64", "v1.0.1", 11, SIG),
            ("arm64", "v1.0.1", 11, "AAAA"),
        ]:
            with self.subTest(arch=arch, tag=tag, build=build), self.assertRaises(ValueError):
                make_feed(arch, tag, build, 100, signature, serialized(first))

    def test_only_verified_feeds_are_pushed(self):
        with tempfile.TemporaryDirectory() as workdir:
            root = Path(workdir)

            def git(*args):
                return subprocess.check_output(["git", *args], cwd=root, text=True).strip()

            git("init", "-q", "--bare", "remote")
            git("init", "-q")
            git("remote", "add", "origin", str(root / "remote"))
            gh = root / "gh"
            gh.write_text('#!/bin/bash\nprintf "%s" "${PAYLOAD:-$5}"\n')
            gh.chmod(0o755)
            (root / "dist").mkdir()
            for arch in ARCHES:
                asset = f"GektusClashX-macos-{arch}.dmg"
                (root / "dist" / asset).write_text(asset)
                directory = root / "feeds" / arch
                directory.mkdir(parents=True)
                (directory / "appcast.xml").write_text(arch)
            parent = root / "feeds/parent"
            parent.write_text("")
            env = {**os.environ, "PATH": f"{root}:{os.environ['PATH']}",
                   "GITHUB_REF_NAME": "v1.0.0", "RUNNER_TEMP": str(root)}

            def publish(**overrides):
                return subprocess.run(["bash", str(SCRIPT), "publish"], cwd=root,
                                      env={**env, **overrides}, text=True, capture_output=True)

            self.assertNotEqual(publish(PAYLOAD="tampered").returncode, 0)
            self.assertEqual(git("ls-remote", "origin"), "")
            for _ in range(2):
                result = publish()
                self.assertEqual(result.returncode, 0, result.stderr)
                parent.write_text(git("rev-parse", "origin/sparkle"))
            self.assertEqual(git("rev-list", "--count", "origin/sparkle"), "2")
            self.assertEqual(git("ls-tree", "--name-only", "-r", "origin/sparkle").splitlines(),
                             ["amd64/appcast.xml", "arm64/appcast.xml"])


if __name__ == "__main__":
    unittest.main()
