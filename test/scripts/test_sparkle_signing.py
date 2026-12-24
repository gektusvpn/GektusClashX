"""Test Linux signing with synthetic files and a public, deterministic test seed."""
import base64
import os
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
APPCAST = ROOT / "tools/macos/appcast.py"
SEED = base64.b64encode(bytes(range(32))).decode()
PUBLIC = "A6EHv/POEL4dcN0Y50vAmWfk1jCbpQ1fHdyGZBJVMbg="
ARCHES = ("arm64", "amd64")
NS = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"


def prepare(root):
    info = root / "macos/Runner/Info.plist"
    info.parent.mkdir(parents=True)
    info.write_bytes(plistlib.dumps({"SUPublicEDKey": PUBLIC}))
    (root / "dist").mkdir()
    (root / "feeds").mkdir()
    (root / "feeds/parent").write_text("")
    for arch in ARCHES:
        (root / f"dist/GektusClashX-macos-{arch}.dmg").write_bytes(
            b"Sparkle test fixture\x00\xff" + arch.encode()
        )


def generate(root, tool, tag="v1.0.0", number=1, seed=SEED):
    env = dict(os.environ, SPARKLE_PRIVATE_KEY=seed,
               GITHUB_REF_NAME=tag, GITHUB_RUN_NUMBER=str(number))
    return subprocess.run([sys.executable, APPCAST, tool], cwd=root, env=env,
                          text=True, capture_output=True)


def check_with_sparkle(root, tool):
    """On macOS, verify the exact files transferred from the Linux job."""
    for arch in ARCHES:
        feed = root / "feeds" / arch / "appcast.xml"
        dmg = root / f"dist/GektusClashX-macos-{arch}.dmg"
        signature = ET.parse(feed).find("channel/item/enclosure").attrib[NS + "edSignature"]
        for args in ([feed], [dmg, signature]):
            subprocess.run([tool, "--ed-key-file", "-", "--verify", *args],
                           input=SEED + "\n", text=True, check=True)


class SparkleSigningTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.tool = Path(tmp.name) / "sparkle-sign"
        subprocess.run(["go", "build", "-o", cls.tool, APPCAST.with_name("sparkle_sign.go")],
                       check=True)

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        prepare(self.root)

    def sign(self, **options):
        result = generate(self.root, self.tool, **options)
        self.assertEqual(result.returncode, 0, result.stderr)
        (self.root / "feeds/parent").write_text("previous")

    def test_signed_preview_retains_stable_and_links_correct_image(self):
        self.sign()
        self.sign(tag="v1.0.1-pre.1", number=2)
        for arch in ARCHES:
            feed = self.root / "feeds" / arch / "appcast.xml"
            items = ET.parse(feed).findall("channel/item")
            self.assertEqual([i.findtext(NS + "shortVersionString") for i in items],
                             ["1.0.1-pre.1", "1.0.0"])
            dmg = self.root / f"dist/GektusClashX-macos-{arch}.dmg"
            enclosure = items[0].find("enclosure").attrib
            self.assertEqual(int(enclosure["length"]), dmg.stat().st_size)
            self.assertTrue(enclosure["url"].endswith("/" + dmg.name))
            for suffix in (b"", b"altered"):
                result = subprocess.run(
                    [self.tool, "verify", PUBLIC, enclosure[NS + "edSignature"]],
                    input=dmg.read_bytes() + suffix, capture_output=True,
                )
                self.assertEqual(result.returncode == 0, not suffix)

    def test_invalid_previous_feed_blocks_release(self):
        self.sign()
        feed = self.root / "feeds/arm64/appcast.xml"
        original = feed.read_bytes()
        for invalid in (original.replace(b"Gektus", b"BADapp"),
                        original.replace(b"length: ", b"length: 9"),
                        original.split(b"<!-- sparkle-signatures:")[0],
                        original + b"unsigned"):
            feed.write_bytes(invalid)
            result = generate(self.root, self.tool, tag="v1.0.1", number=2)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(feed.read_bytes(), invalid)

    def test_reject_wrong_seed_and_empty_image(self):
        for seed in ("invalid-seed", base64.b64encode(bytes(32)).decode()):
            result = generate(self.root, self.tool, seed=seed)
            self.assertNotEqual(result.returncode, 0)
            self.assertNotIn(seed, result.stdout + result.stderr)
        (self.root / "dist/GektusClashX-macos-arm64.dmg").write_bytes(b"")
        result = generate(self.root, self.tool)
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.root / "feeds/arm64/appcast.xml").exists())

    def test_verify_downloads_before_publication(self):
        self.sign(tag="v1.0.0-pre.3", number=15)

        def verify(tag="v1.0.0-pre.3", number="15"):
            return subprocess.run(
                [sys.executable, "-B", APPCAST.with_name("verify_sparkle.py"), tag, number],
                cwd=self.root, capture_output=True, text=True,
            )

        result = verify()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotEqual(verify(number="16").returncode, 0)
        self.assertNotEqual(verify(tag="v1.0.0").returncode, 0)
        for path in [self.root / "dist/GektusClashX-macos-arm64.dmg",
                     self.root / "feeds/amd64/appcast.xml"]:
            original = path.read_bytes()
            # Preserve the length so only the signature can catch the change.
            path.write_bytes(b"X" + original[1:])
            self.assertNotEqual(verify().returncode, 0)
            path.write_bytes(original)


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "fixture":
        directory = Path(sys.argv[2])
        prepare(directory)
        result = generate(directory, Path(sys.argv[3]).resolve())
        if result.returncode:
            sys.exit(result.stderr)
    elif len(sys.argv) == 4 and sys.argv[1] == "check":
        check_with_sparkle(Path(sys.argv[2]), sys.argv[3])
    else:
        unittest.main()
