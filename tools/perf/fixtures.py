#!/usr/bin/env python3
"""Write JSON (also YAML) subscription fixtures for a loopback-only HTTP server."""
import argparse
import json
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


class FixtureHandler(SimpleHTTPRequestHandler):
    def send_head(self):
        if self.path == "/generate_204":
            self.send_response(204)
            self.end_headers()
            return None
        return super().send_head()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--port", type=int, default=8877)
    parser.add_argument("--serve", action="store_true")
    args = parser.parse_args()
    if not 1024 <= args.port <= 65535:
        parser.error("port must be between 1024 and 65535")
    args.output.mkdir(parents=True, exist_ok=True)
    base = f"http://127.0.0.1:{args.port}"

    def write(name, data):
        (args.output / name).write_text(json.dumps(data) + "\n")

    for count in (10, 100, 500, 1000, 3000):
        nodes = [{"name": f"Synthetic-{i:05d}", "type": "direct"} for i in range(count)]
        settings = {"rules": ["MATCH,Select"], "tun": {"mtu": 1500}}
        write(f"inline-{count}.yaml", {
            **settings,
            "proxies": nodes,
            "proxy-groups": [
                {"name": "Select", "type": "select", "proxies": [n["name"] for n in nodes]}
            ],
        })
        write(f"feed-{count}.yaml", {"proxies": nodes[::2]})
        write(f"mixed-{count}.yaml", {
            **settings,
            "proxies": nodes[1::2],
            "proxy-providers": {
                "local": {"type": "http", "url": f"{base}/feed-{count}.yaml", "interval": 3600, "proxy": "DIRECT"}
            },
            "proxy-groups": [
                {"name": "Select", "type": "select", "proxies": ["Auto", "Fallback"], "use": ["local"]},
                {"name": "Auto", "type": "url-test", "url": " ", "interval": 0,
                 "proxies": [n["name"] for n in nodes[1::2]], "use": ["local"]},
                {"name": "Fallback", "type": "fallback", "url": " ", "interval": 0, "use": ["local"]},
            ],
            "rule-providers": {
                "local-rules": {"type": "http", "url": f"{base}/rules.txt", "format": "text", "behavior": "domain", "proxy": "DIRECT"}
            },
            "rules": ["RULE-SET,local-rules,REJECT", "MATCH,Select"],
        })
    write("feed-lte.yaml", {
        "proxies": [{"name": f"LTE-{suffix}", "type": "direct"} for suffix in ("A", "B")]
    })
    write("lte.yaml", {
        "dns": {
            "enable": True, "nameserver": ["rcode://success"], "fallback": [],
            "fallback-filter": {"geoip": False},
        },
        "tun": {"mtu": 1500},
        "proxy-providers": {
            "lte": {"type": "http", "url": f"{base}/feed-lte.yaml", "path": "./providers/lte.yaml",
                    "interval": 3600, "proxy": "DIRECT", "health-check": {
                        "enable": True, "url": f"{base}/generate_204", "interval": 120,
                        "timeout": 2000, "lazy": False, "expected-status": 204,
                    }}
        },
        "proxy-groups": [{"name": "LTE", "type": "fallback", "use": ["lte"]}],
        "rules": ["MATCH,LTE"],
    })
    (args.output / "rules.txt").write_text("".join(f"synthetic-{i:05d}.test\n" for i in range(10000)))
    if args.serve:
        handler = partial(FixtureHandler, directory=args.output)
        with ThreadingHTTPServer(("127.0.0.1", args.port), handler) as server:
            server.serve_forever()


if __name__ == "__main__":
    main()
