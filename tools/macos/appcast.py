"""Build and sign Sparkle feeds on a Mac before publishing a GitHub release."""
import base64
import os
import plistlib
import re
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

NS = "http://www.andymatuschak.org/xml-namespaces/sparkle"
ET.register_namespace("sparkle", NS)
BUNDLE_ID = "com.gektus.clashx"
REPOSITORY = "gektusvpn/GektusClashX"
ARCHES = ("arm64", "amd64")


def key_for_version(version):
    match = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)(?:-pre\.(\d+))?", version)
    if not match:
        raise ValueError(f"Invalid release version {version}")
    major, minor, patch, preview = match.groups()
    return (int(major), int(minor), int(patch), preview is None, int(preview or 0))


def make_feed(arch, tag, build, size, signature, previous=None):
    version = tag.removeprefix("v")
    if arch not in ARCHES or not tag.startswith("v") or build < 1 or size < 1:
        raise ValueError("Invalid Mac release metadata")
    if len(base64.b64decode(signature, validate=True)) != 64:
        raise ValueError("Invalid Ed25519 signature")
    current = key_for_version(version)
    preview = "-pre." in version
    rss = ET.Element("rss", version="2.0")
    channel = ET.SubElement(rss, "channel")
    ET.SubElement(channel, "title").text = f"GektusClashX ({arch})"
    ET.SubElement(channel, f"{{{NS}}}bundleIdentifier").text = BUNDLE_ID
    item = ET.SubElement(channel, "item")
    ET.SubElement(item, "title").text = f"GektusClashX {version}"
    ET.SubElement(item, f"{{{NS}}}version").text = str(build)
    ET.SubElement(item, f"{{{NS}}}shortVersionString").text = version
    ET.SubElement(item, f"{{{NS}}}minimumSystemVersion").text = "12.0"
    if preview:
        ET.SubElement(item, f"{{{NS}}}channel").text = "testing"
    ET.SubElement(item, "enclosure", {
        "url": f"https://github.com/{REPOSITORY}/releases/download/{tag}/GektusClashX-macos-{arch}.dmg",
        "length": str(size),
        "type": "application/octet-stream",
        f"{{{NS}}}edSignature": signature,
    })

    # Testing sees both channels. Stable clients must still find the last
    # production version when a newer preview is published.
    if previous is not None:
        old = ET.parse(previous).find("channel")
        if old.findtext(f"{{{NS}}}bundleIdentifier") != BUNDLE_ID:
            raise ValueError("Wrong application in previous feed")
        for entry in old.findall("item"):
            old_build = int(entry.findtext(f"{{{NS}}}version"))
            old_version = key_for_version(entry.findtext(f"{{{NS}}}shortVersionString"))
            url = entry.find("enclosure").attrib["url"]
            if not url.endswith(f"/GektusClashX-macos-{arch}.dmg"):
                raise ValueError("Wrong architecture in previous feed")
            if old_build >= build or old_version >= current:
                raise ValueError("Refusing to publish an older or duplicate release")
            if preview and entry.find(f"{{{NS}}}channel") is None:
                channel.append(entry)
    ET.indent(rss)
    return ET.ElementTree(rss)


def sign_feeds(tool):
    secret = os.environ.pop("SPARKLE_PRIVATE_KEY").strip()
    if len(base64.b64decode(secret, validate=True)) != 32:
        raise ValueError("Expected an exported 32-byte Sparkle seed")
    with open("macos/Runner/Info.plist", "rb") as info:
        public_key = plistlib.load(info)["SUPublicEDKey"]
    # CryptoKit derives the public key without modifying the runner keychain.
    derive = """
    import CryptoKit
    import Foundation
    let seed = Data(base64Encoded: readLine()!)!
    print(try Curve25519.Signing.PrivateKey(rawRepresentation: seed).publicKey.rawRepresentation.base64EncodedString())
    """
    public = subprocess.check_output(["swift", "-e", derive], input=secret + "\n", text=True)
    if public.strip() != public_key:
        raise ValueError("SPARKLE_PRIVATE_KEY does not match SUPublicEDKey")

    def sign(*args):
        return subprocess.check_output(
            [tool, "--ed-key-file", "-", *args], text=True, input=secret + "\n"
        ).strip()

    for arch in ARCHES:
        dmg = Path(f"dist/GektusClashX-macos-{arch}.dmg")
        feed = Path("feeds", arch, "appcast.xml")
        feed.parent.mkdir(parents=True, exist_ok=True)
        previous = None
        if Path("feeds/parent").read_text().strip():
            sign("--verify", feed)
            previous = feed
        signature = sign("-p", dmg)
        sign("--verify", dmg, signature)
        tree = make_feed(arch, os.environ["GITHUB_REF_NAME"],
                         int(os.environ["GITHUB_RUN_NUMBER"]), dmg.stat().st_size,
                         signature, previous)
        tree.write(feed, encoding="utf-8", xml_declaration=True)
        sign(feed)
        sign("--verify", feed)


if __name__ == "__main__":
    sign_feeds(sys.argv[1])
