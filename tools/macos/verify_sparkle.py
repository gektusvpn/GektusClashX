"""Verify the files received by the publication job without access to the signing key."""
import base64
import plistlib
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from appcast import ARCHES, BUNDLE_ID, NS, REPOSITORY


def verify_file(key, path, signature):
    sig = key.with_suffix(".sig")
    sig.write_bytes(base64.b64decode(signature, validate=True))
    subprocess.run([
        "openssl", "pkeyutl", "-verify", "-pubin", "-inkey", key,
        "-keyform", "DER", "-rawin", "-in", path, "-sigfile", sig,
    ], check=True)


def verify_release(tag, build):
    info = plistlib.loads(Path("macos/Runner/Info.plist").read_bytes())
    public = base64.b64decode(info["SUPublicEDKey"], validate=True)
    if len(public) != 32:
        raise ValueError("Invalid Sparkle public key")

    ns = "{" + NS + "}"
    with tempfile.TemporaryDirectory() as temp:
        key = Path(temp) / "public.der"
        # RFC 8410 SubjectPublicKeyInfo for Ed25519, followed by the raw key.
        key.write_bytes(bytes.fromhex("302a300506032b6570032100") + public)
        for arch in ARCHES:
            feed = Path("feeds", arch, "appcast.xml").read_bytes()
            xml, marker, trailer = feed.rpartition(b"<!-- sparkle-signatures:\n")
            fields = re.fullmatch(rb"edSignature: (\S+)\nlength: (\d+)\n-->\n?", trailer)
            if not marker or not fields or int(fields[2]) != len(xml):
                raise ValueError(f"Invalid {arch} feed signature block")
            content = Path(temp) / "appcast.xml"
            content.write_bytes(xml)
            verify_file(key, content, fields[1])

            channel = ET.fromstring(xml).find("channel")
            item = channel.find("item")
            enclosure = item.find("enclosure")
            image = Path("dist", f"GektusClashX-macos-{arch}.dmg")
            expected_url = f"https://github.com/{REPOSITORY}/releases/download/{tag}/{image.name}"
            if (channel.findtext(ns + "bundleIdentifier") != BUNDLE_ID
                    or item.findtext(ns + "shortVersionString") != tag.removeprefix("v")
                    or item.findtext(ns + "version") != build
                    or item.findtext(ns + "channel") != ("testing" if "-pre." in tag else None)
                    or enclosure.get("url") != expected_url
                    or enclosure.get("length") != str(image.stat().st_size)):
                raise ValueError(f"Feed does not match {image.name} for {tag} build {build}")
            verify_file(key, image, enclosure.attrib[ns + "edSignature"])


if __name__ == "__main__":
    verify_release(*sys.argv[1:])
