"""Reconcile the frozen schema census and release artifacts from the repo root."""
import hashlib
import json
from pathlib import Path
import re
import subprocess

BASE = "b88da47511b49bc96400facaa6cac0429dcd58a9"
PACKAGE = Path("packages/ollama_dart")
SPEC = PACKAGE / "specs/openapi.json"
CONFIG = PACKAGE / ".agents/skills/openapi-ollama/config"


def baseline(path):
    return subprocess.check_output(["git", "show", f"{BASE}:{path}"])


def digest(data):
    return hashlib.sha256(data).hexdigest()


def check():
    previous = json.loads(baseline(SPEC))
    candidate = json.loads(SPEC.read_bytes())
    metadata = SPEC.with_name("spec_metadata.json")
    old_meta = json.loads(baseline(metadata))["specs"]["main"]
    current = json.loads(metadata.read_bytes())["specs"]["main"]
    assert current["normalized_sha256"] == digest(SPEC.read_bytes())
    assert current["normalized_sha256"] == "474c16e891dc6a0e2fc15d2b1b2b845318801d0d5147c446c42111dc26c16ade"
    assert current["source_sha256"] == "a4881e43cd56faf8809b3c9cee70ba70369a155d95d2d3cdf364be70c3e150d4"
    assert current["version_history"][:-1] == old_meta.pop("version_history")
    old_meta["version"] = old_meta.pop("current_version")
    old_meta["fetched_at"] = old_meta.pop("last_fetched")
    old_meta["normalized_sha256"] = digest(baseline(SPEC))
    assert current["version_history"][-1] == old_meta
    assert candidate["info"]["version"] == current["current_version"] == old_meta["version"]

    manifest = json.loads((CONFIG / "manifest.json").read_bytes())
    audit = json.loads((CONFIG / "specs.json").read_bytes())["specs"]["main"]["audit"]
    assert current["reference_clients"]["python"] == audit["reference_impl"]["ref"]
    types = manifest["types"]
    schemas = candidate["components"]["schemas"]
    old_schemas = previous["components"]["schemas"]
    assert len(schemas) == 87 and len(old_schemas) == 56
    assert not old_schemas.keys() - schemas.keys()
    assert not previous["paths"].keys() - candidate["paths"].keys()
    assert len(candidate["paths"]) == 28 and len(previous["paths"]) == 16

    adapters = set(audit["excluded_schemas"])
    assert len(adapters) == 25
    assert all(k.startswith(("Anthropic", "OpenAI")) and "Audio" not in k and "Speech" not in k
               for k in adapters)
    omitted = {p for p in candidate["paths"] if any(
        re.match(pattern, p) for pattern in manifest["coverage"]["excluded_paths"])}
    assert omitted == {"/v1/" + path for path in (
        "chat/completions", "completions", "embeddings", "messages",
        "models", "models/{model}", "responses")}
    manual = {"OpenAIAudioErrorResponse", "OpenAIAudioTextRequest",
              "OpenAIAudioTranslationRequest", "ModelOptions",
              "SystemOneConfidence", "SystemOneProbabilities"}
    assert {k for k, v in types.items() if v["kind"] == "skip"} == adapters | manual
    barrel = (PACKAGE / "lib/ollama_dart.dart").read_text()
    for name in schemas:
        entry = types[name]
        assert entry["schema"] == name, name
        if name in adapters | {"SystemOneConfidence", "SystemOneProbabilities"}:
            assert entry["note"], name
            continue
        path = entry["file"]
        dart = (PACKAGE / path).read_text()
        assert re.search(r"\b(?:class|enum|typedef) " + entry["dart_class"] + r"\b", dart), name
        assert path.removeprefix("lib/") in barrel, name
    print("Verified history, normalized snapshot, 28 paths and 87 schema dispositions.")


if __name__ == "__main__":
    check()
