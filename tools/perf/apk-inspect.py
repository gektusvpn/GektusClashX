#!/usr/bin/env python3
"""Account for APK bytes and inspect ELF load segments without rewriting the APK."""
import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re
import struct
import zipfile


SIGNATURE_MAGIC = b"APK Sig Block 42"
LOCAL_HEADER = struct.Struct("<4s5H3I2H")
DIAGNOSTIC_ASSET = re.compile(
    r"(?:^|/)(?:perf_diagnostics|fixtures|integration_test|tools/perf)(?:/|$)"
    r"|\.(?:pprof|log)$"
)


def category(name):
    if name.startswith("lib/"):
        library = name.rsplit("/", 1)[-1]
        return library if library in {"libclash.so", "libflutter.so", "libapp.so"} else "other JNI"
    if name.startswith("assets/flutter_assets/"):
        if name.casefold().endswith((".ttf", ".otf", ".woff", ".woff2")):
            return "Flutter fonts"
        if name.casefold().endswith((".png", ".svg", ".jpg", ".jpeg", ".webp", ".gif", ".ico")):
            return "Flutter images"
        if name.casefold().endswith(".arb"):
            return "Flutter locale assets"
        return "other Flutter assets"
    if re.fullmatch(r"classes\d*\.dex", name):
        return "DEX"
    if name.startswith("res/") or name in {"AndroidManifest.xml", "resources.arsc"}:
        return "Android resources"
    if name.startswith("META-INF/"):
        return "META-INF"
    return "other entries"


def signature_size(raw, central):
    if central < 32:
        return 0
    raw.seek(central - 24)
    size, magic = struct.unpack("<Q16s", raw.read(24))
    if magic != SIGNATURE_MAGIC:
        return 0
    if size < 24 or size + 8 > central:
        raise ValueError("invalid APK signing block size")
    raw.seek(central - size - 8)
    if struct.unpack("<Q", raw.read(8))[0] != size:
        raise ValueError("APK signing block size fields disagree")
    return size + 8


def elf_load_alignment(src):
    header = src.read(64)
    if header[:4] != b"\x7fELF":
        raise ValueError("native library does not contain ELF")
    endian = {1: "<", 2: ">"}[header[5]]
    is_64 = header[4] == 2
    if is_64:
        offset = struct.unpack_from(endian + "Q", header, 32)[0]
        entry_size, count = struct.unpack_from(endian + "HH", header, 54)
        fields = struct.Struct(endian + "II6Q")
        offset_index, vaddr_index = 2, 3
    else:
        offset = struct.unpack_from(endian + "I", header, 28)[0]
        entry_size, count = struct.unpack_from(endian + "HH", header, 42)
        fields = struct.Struct(endian + "8I")
        offset_index, vaddr_index = 1, 2
    if not fields.size <= entry_size <= 512 or count > 512:
        raise ValueError("invalid ELF program header table")
    src.seek(offset)
    result = []
    for _ in range(count):
        values = fields.unpack_from(src.read(entry_size))
        if values[0] == 1:  # PT_LOAD
            alignment = values[-1]
            result.append({
                "alignment": alignment,
                "congruent_16k": (values[offset_index] - values[vaddr_index]) % 16384 == 0,
            })
    return result


def inspect(path):
    categories = defaultdict(lambda: {"raw": 0, "compressed": 0, "methods": {}})
    alignments = {}
    gaps = []
    suspects = []
    duplicates = defaultdict(list)
    native = {}
    local_header_bytes = 0
    local_extras = 0
    descriptors = 0
    payload_end = 0
    checked_assets = {"debug_kernel": False, "integration_test_dex": False}
    with path.open("rb") as raw, zipfile.ZipFile(raw) as apk:
        size = path.stat().st_size
        signing = signature_size(raw, apk.start_dir)
        for entry in sorted(apk.infolist(), key=lambda info: info.header_offset):
            if entry.header_offset < payload_end:
                raise ValueError(f"overlapping ZIP entries near {entry.filename}")
            if entry.header_offset != payload_end:
                gaps.append((payload_end, entry.header_offset - payload_end, entry.filename))
            raw.seek(entry.header_offset)
            header = LOCAL_HEADER.unpack(raw.read(LOCAL_HEADER.size))
            if header[0] != b"PK\x03\x04":
                raise ValueError(f"bad local ZIP header for {entry.filename}")
            filename_len, extra_len = header[-2:]
            data_offset = entry.header_offset + LOCAL_HEADER.size + filename_len + extra_len
            local_header_bytes += LOCAL_HEADER.size + filename_len
            local_extras += extra_len
            payload_end = data_offset + entry.compress_size
            if entry.flag_bits & 8:
                raw.seek(payload_end)
                wide = (entry.file_size > zipfile.ZIP64_LIMIT or
                        entry.compress_size > zipfile.ZIP64_LIMIT or
                        0xffffffff in header[7:9])
                n = (20 if wide else 12) + (4 if raw.read(4) == b"PK\x07\x08" else 0)
                descriptors += n
                payload_end += n

            name = entry.filename
            group = categories[category(name)]
            group["raw"] += entry.file_size
            group["compressed"] += entry.compress_size
            method = {0: "stored", 8: "deflate"}.get(entry.compress_type, str(entry.compress_type))
            group["methods"][method] = group["methods"].get(method, 0) + entry.compress_size
            if DIAGNOSTIC_ASSET.search(name):
                suspects.append(name)
            if name.endswith("/kernel_blob.bin"):
                checked_assets["debug_kernel"] = True
            if name.startswith("lib/") and name.endswith(".so"):
                with apk.open(entry) as library:
                    alignments[name] = elf_load_alignment(library)
                native[name] = {"raw": entry.file_size, "compressed": entry.compress_size,
                                "zip_method": method, "data_offset_mod_16k": data_offset % 16384}
            if category(name) == "DEX":
                if b"Ldev/flutter/plugins/integration_test/IntegrationTestPlugin;" in apk.read(entry):
                    checked_assets["integration_test_dex"] = True
            if entry.file_size and not entry.is_dir():
                duplicates[(entry.file_size, entry.CRC)].append(name)
        if payload_end < apk.start_dir - signing:
            gaps.append((payload_end, apk.start_dir - signing - payload_end, "before signature/central directory"))
        duplicates_verified = []
        for candidates in duplicates.values():
            if len(candidates) < 2:
                continue
            contents = defaultdict(list)
            for name in candidates:
                with apk.open(name) as duplicate:
                    contents[hashlib.file_digest(duplicate, "sha256").hexdigest()].append(name)
            duplicates_verified.extend(group for group in contents.values() if len(group) > 1)
        zip_tail = size - apk.start_dir
        gap_bytes = sum(gap[1] for gap in gaps)
        if size != (sum(v["compressed"] for v in categories.values()) + local_header_bytes +
                    local_extras + descriptors + gap_bytes + signing + zip_tail):
            raise ValueError("ZIP accounting did not reconcile")
    return {
        "file": path.name, "bytes": size, "categories": dict(sorted(categories.items())),
        "zip": {"headers": local_header_bytes, "local_extra_bytes": local_extras,
                "data_descriptors": descriptors, "gap_bytes": gap_bytes, "gaps": gaps,
                "apk_signing_block": signing, "central_directory_and_eocd": zip_tail},
        "abi": sorted({name.split("/")[1] for name in native}),
        "libraries": dict(sorted(native.items())), "elf_load": dict(sorted(alignments.items())),
        "duplicate_contents": duplicates_verified, "diagnostic_paths": suspects,
        **checked_assets,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--release", action="store_true", help="reject known diagnostic APK entries")
    parser.add_argument("apks", type=Path, nargs="+")
    args = parser.parse_args()
    for path in args.apks:
        report = inspect(path)
        print(json.dumps(report, sort_keys=True), flush=True)
        if args.release and (report["diagnostic_paths"] or report["debug_kernel"] or
                             report["integration_test_dex"]):
            parser.error(f"{path}: diagnostic content in release APK")


if __name__ == "__main__":
    main()
