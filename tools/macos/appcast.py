"""Build and sign Sparkle feeds before publishing a GitHub release."""
import base64
import io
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


# Sparkle 2.11 appends this comment to the exact bytes it signed. Never
# reserialize an existing feed before verifying its signature and byte count.
TRAILER = b"<!-- sparkle-signatures:\n"


def verified_feed(tool, public_key, path):
    content, marker, trailer = path.read_bytes().rpartition(TRAILER)
    match = re.fullmatch(rb"edSignature: ([A-Za-z0-9+/]{86}==)\nlength: ([0-9]+)\n-->\n?", trailer)
    if not marker or TRAILER in content or not match or int(match[2]) != len(content):
        raise ValueError("Invalid Sparkle signature trailer")
    subprocess.run([tool, "verify", public_key, match[1].decode("ascii")],
                   input=content, check=True)
    return io.BytesIO(content)


def sign_feeds(tool):
    secret = os.environ.pop("SPARKLE_PRIVATE_KEY").strip()
    with open("macos/Runner/Info.plist", "rb") as info:
        public_key = plistlib.load(info)["SUPublicEDKey"]

    def sign(path):
        return subprocess.check_output(
            [tool, "sign", public_key, path], text=True, input=secret
        ).strip()

    has_previous = bool(Path("feeds/parent").read_text().strip())
    for arch in ARCHES:
        dmg = Path(f"dist/GektusClashX-macos-{arch}.dmg")
        feed = Path("feeds", arch, "appcast.xml")
        feed.parent.mkdir(parents=True, exist_ok=True)
        previous = verified_feed(tool, public_key, feed) if has_previous else None
        tree = make_feed(arch, os.environ["GITHUB_REF_NAME"],
                         int(os.environ["GITHUB_RUN_NUMBER"]), dmg.stat().st_size,
                         sign(dmg), previous)
        tree.write(feed, encoding="utf-8", xml_declaration=True)
        size = feed.stat().st_size
        signature = sign(feed)
        with feed.open("ab") as output:
            output.write(TRAILER)
            output.write(f"edSignature: {signature}\nlength: {size}\n-->\n".encode("ascii"))
        verified_feed(tool, public_key, feed)


if __name__ == "__main__":
    sign_feeds(sys.argv[1])
