"""Verify the frozen SDK bundles before staging the sole Claude candidate."""
import gzip
import hashlib
import json
import subprocess
import sys
from pathlib import Path

BASE = "92ae77a8c30fc28114c225e76c9f4c6d1d70b0b7"
PACKAGE = Path("packages/anthropic_sdk_dart")
CONFIG = ".agents/skills/openapi-anthropic/config"


def frozen(path):
    return subprocess.check_output(["git", "show", f"{BASE}:{PACKAGE / path}"])


def check(directory):
    for path in ("specs/spec_metadata.json", "specs/openapi.yaml",
                 f"{CONFIG}/specs.json", f"{CONFIG}/manifest.json"):
        if (PACKAGE / path).read_bytes() != frozen(path):
            raise ValueError(f"Unexpected change since {BASE} in {path}")
    meta = json.loads(frozen("specs/spec_metadata.json"))["specs"]["main"]
    canonical = frozen("specs/openapi.yaml")
    for language in ("rust", "typescript", "python"):
        pin = meta["source_bundles"][language]
        archive = (directory / f"{language}.gz").read_bytes()
        if hashlib.sha256(archive).hexdigest() != pin["source_sha256"]:
            raise ValueError(f"Unexpected {language} archive")
        data = gzip.decompress(archive)
        if json.loads(data) != json.loads(canonical):
            raise ValueError(f"Changed {language} contract")
        if data != canonical or hashlib.sha256(data).hexdigest() != pin["file_sha256"]:
            raise ValueError(f"Changed {language} bytes")
        print(language, pin["release"], pin["ref"], pin["file_sha256"])
    (directory / "latest-main.json").write_bytes(data)


if __name__ == "__main__":
    check(Path(sys.argv[1]))
