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
    source = "a5b506379a2d9e5584453b1427016bc030b627fc"
    assert current["source_commit"] == source
    assert current["source_url"] == f"https://raw.githubusercontent.com/ollama/ollama/{source}/docs/openapi.yaml"
    assert current["target_release"] == "v0.40.26"
    assert current["target_release_commit"] == "e26e8ad74e547a85e3c723c7410cee2ffe87cedf"
    assert current["reference_clients"] == {
        "python": "e49895cccdcb4d97550563519482d78baadf2cbc",
        "javascript": "2b12fad6475c9f0e92a19793412293c9ecfaef18",
    }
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
    names = {
        "Thinking": "ModelThinking", "Ps": "RunningModel",
        "OpenAIAudioTextRequest": "TranscriptionRequest",
        "OpenAIAudioTranslationRequest": "TranslationRequest",
        "OpenAIAudioTextResponse": "TranscriptionResponse",
        "OpenAIAudioVerboseTextResponse": "TranscriptionResponse",
        "OpenAISpeechRequest": "SpeechRequest",
        "OpenAIAudioErrorResponse": "ApiException",
        "SystemOneConfidence": "double",
        "SystemOneProbabilities": "Map<String, double>",
    }
    answers = "lib/src/models/system_one/system_one_answer.dart"
    multipart = "lib/src/models/audio/audio_text_request.dart"
    audio = "resources/audio_resource_test.dart"
    decisions = "models/system_one_test.dart"
    evidence = {
        "OpenAIAudioTextRequest": (multipart, audio, "createTranscription("),
        "OpenAIAudioTranslationRequest": (multipart, audio, "createTranslation("),
        "OpenAIAudioErrorResponse": ("lib/src/errors/exceptions.dart", audio, "e.details"),
        "SystemOneConfidence": (answers, decisions, "choice.confidence"),
        "SystemOneProbabilities": (answers, decisions, "choice.probabilities"),
        "ModelOptions": ("lib/src/models/metadata/model_options.dart",
                         "resources/native_contract_test.dart", "'draft_num_predict': 0"),
    }
    assert set(evidence) == manual
    for name, (path, test, marker) in evidence.items():
        assert types[name]["file"] == path, name
        assert marker in (PACKAGE / "test/unit" / test).read_text(), name
    for name in schemas:
        entry = types[name]
        assert entry["schema"] == name, name
        assert entry["dart_class"] == names.get(name, name), name
        if name in adapters:
            assert entry["note"], name
            continue
        path = entry["file"]
        dart = (PACKAGE / path).read_text()
        symbol = entry["dart_class"]
        if name in {"SystemOneConfidence", "SystemOneProbabilities"}:
            key = "confidence" if name.endswith("Confidence") else "probabilities"
            codec = "systemOneDouble" if key == "confidence" else "systemOneProbabilities"
            assert f"final {symbol} {key};" in dart and f"{key}: {codec}(" in dart
            symbol = "SystemOneChoiceAnswer"
        assert re.search(r"\b(?:class|enum|typedef) " + symbol + r"\b", dart), name
        uri = re.escape(path.removeprefix("lib/"))
        export = re.search(rf"export '{uri}'([^;]*);", barrel)
        assert export, name
        directive = export.group(1).strip()
        if directive:
            assert directive.split()[0] == "show" and symbol in re.split(r"[,\s]+", directive), name
    print("Verified history, normalized snapshot, 28 paths and 87 schema dispositions.")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    check()
