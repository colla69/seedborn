"""Installs only the Godot export templates Seedborn needs.

The official template archive is over 1 GB. This reads its zip index over HTTP
range requests and downloads only the named files.
Usage: python3 scripts/install_templates.py <godot-version> <target-dir> <file>...
"""

import io
import sys
import urllib.request
import zipfile


class HttpFile(io.RawIOBase):
    """A read-only, seekable file over HTTP range requests."""

    def __init__(self, url: str) -> None:
        self.url = url
        self.pos = 0
        request = urllib.request.Request(url, method="HEAD")
        with urllib.request.urlopen(request) as response:
            self.size = int(response.headers["Content-Length"])
            self.url = response.url  # follow the release redirect once

    def seekable(self) -> bool:
        return True

    def readable(self) -> bool:
        return True

    def seek(self, offset: int, whence: int = io.SEEK_SET) -> int:
        base = {io.SEEK_SET: 0, io.SEEK_CUR: self.pos, io.SEEK_END: self.size}[whence]
        self.pos = base + offset
        return self.pos

    def tell(self) -> int:
        return self.pos

    def readinto(self, buffer) -> int:
        if self.pos >= self.size or len(buffer) == 0:
            return 0
        end = min(self.pos + len(buffer), self.size) - 1
        request = urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{end}"})
        with urllib.request.urlopen(request) as response:
            data = response.read()
        buffer[: len(data)] = data
        self.pos += len(data)
        return len(data)


def main() -> None:
    version, target, *names = sys.argv[1:]
    url = (
        "https://github.com/godotengine/godot/releases/download/"
        f"{version}/Godot_v{version}_export_templates.tpz"
    )
    archive = zipfile.ZipFile(io.BufferedReader(HttpFile(url), buffer_size=1 << 20))
    for name in names:
        member = f"templates/{name}"
        with archive.open(member) as source, open(f"{target}/{name}", "wb") as out:
            while chunk := source.read(1 << 20):
                out.write(chunk)
        print(f"installed {name}")


if __name__ == "__main__":
    main()
