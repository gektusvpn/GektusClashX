"""Check the bundled core's desktop IPC without TUN, root, or network changes."""
import json
from pathlib import Path
import socket
import subprocess
import sys
import tempfile


def check_core(executable, expected_version):
    # macOS has a short limit on Unix socket paths. Use a private directory.
    with tempfile.TemporaryDirectory(dir="/tmp") as directory, socket.socket(socket.AF_UNIX) as server:
        address = str(Path(directory) / "core.sock")
        server.bind(address)
        server.listen(1)
        server.settimeout(15)
        with subprocess.Popen([str(Path(executable).resolve()), address], cwd=directory) as core:
            try:
                connection, _ = server.accept()
                with connection, connection.makefile("rb") as responses:
                    connection.settimeout(10)
                    for method, expected in (("getIsInit", False), ("getCoreVersion", expected_version)):
                        request = {"id": method, "method": method, "data": None}
                        connection.sendall(json.dumps(request).encode() + b"\n")
                        reply = json.loads(responses.readline())
                        if (reply.get("id") != method or reply.get("method") != method
                                or reply.get("code") != 0 or reply.get("data") != expected):
                            raise RuntimeError(f"Unexpected reply from {method}: {reply}")
                if core.wait(timeout=10) != 0:
                    raise RuntimeError("Core did not exit cleanly after disconnect")
            finally:
                if core.poll() is None:
                    core.kill()
    print(f"Core {expected_version} passed the IPC check")


if __name__ == "__main__":
    check_core(sys.argv[1], sys.argv[2])
