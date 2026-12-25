"""Offline checks for December inventory, skip evidence and example entry points.

Run with Python 3 from any checkout of the promotion commit. This checks links
between source, inventory and tests. Run the tests separately for behavior.
"""
import hashlib
import json
from pathlib import Path
import re
import subprocess

HERE = Path(__file__).resolve().parent
PACKAGE = HERE.parents[1]
BASE = "b88da47511b49bc96400facaa6cac0429dcd58a9"


def read(path):
    return json.loads(path.read_bytes())


def rows(name):
    return [json.loads(line) for line in (HERE / name).read_text().splitlines()]


def check(value, context):
    if not value:
        raise ValueError(context)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def validate_inventory():
    meta = read(PACKAGE / "specs/spec_metadata.json")
    pins = read(HERE / "pins.json")
    operations, schemas = [], []
    for spec, filename in (("main", "openapi.json"), ("interactions", "openapi-interactions.json"),
                           ("live", "live-api-schema.json")):
        path = PACKAGE / "specs" / filename
        source = read(path)
        record = meta["specs"][spec]
        check(digest(path) == record["sha256"], spec)
        previous = json.loads(subprocess.check_output(
            ["git", "show", f"{BASE}:packages/googleai_dart/specs/{filename}"], cwd=PACKAGE))
        if spec == "main":
            check(source == previous and digest(path) == pins[filename], spec)
        else:
            check(record["version_history"][-1]["sha256"] == pins[filename], spec)
        if spec == "live":
            check(digest(path.with_name(record["source_file"])) == digest(path), spec)
            source.pop("info")
            previous.pop("info")
            check(previous == source, "Bidi protocol changed")
            continue
        if spec == "interactions":
            check(digest(path) == pins["latest-interactions.json"], spec)
            manifest = read(PACKAGE / ".agents/skills/openapi-googleai/config/manifest.json")
            content = manifest["types"]["interactions:Content"]
            schemas_by_name = source["components"]["schemas"]
            expected = {}
            for variant in schemas_by_name["Content"]["oneOf"]:
                ref = variant["$ref"]
                target = schemas_by_name[ref.split("/")[-1]]
                expected[target["properties"]["type"]["const"]] = ref
            check(content["discriminator"] == {"field": "type", "mapping": expected}
                  and not content.get("excluded_properties"), "Content discriminator")
            check(record["raw_sha256"] == pins["interactions.raw.json"], spec)
        for route, methods in source["paths"].items():
            for method, operation in methods.items():
                if method in {"delete", "get", "post", "put", "patch"}:
                    operations.append([spec, method.upper(), route, operation.get("operationId")])
        for name, obj in source["components"]["schemas"].items():
            schemas.append([spec, name, sorted(obj.get("properties", {}))])
    check(sorted(operations) == sorted(r[:4] for r in rows("operations.jsonl")), "operation drift")
    check(sorted(schemas) == sorted([r[0], r[1], r[4]] for r in rows("schemas.jsonl")), "schema drift")
    print(len(operations), "operations,", len(schemas), "schemas")


# Each sequence belongs to one executable. A mention in a different file
# or in an index cannot satisfy the check for that example.
WORKFLOWS = {
    "live": ("client.createLiveClient(", "await liveClient.connect(", "in session.messages)",
             "break responsesLoop;", "await session.close()", "await liveClient.close()"),
    "live_music": ("LIVE_MUSIC_GATEWAY", "client.createLiveMusicClient(", "await music.connect(",
                   "setWeightedPrompts(", "..play()", "in session.messages.timeout(", "await music.close()"),
    "genie_webrtc": ("await client.interactions.genie.connectWebRtc(", "authToken: token.value",
                     "BrowserGenieWebRtcPeer(mediaElement:", "current.send(const GenieWorldSetup(",
                     "in current.receive()", "await session?.detach()"),
    "live_interactions": ("await client.interactions.live.start(", "in session.receive().timeout(",
                          "session.input(", "await session.complete()", "await session.detach()"),
    "agents": ("await client.agents.templates.list(", "await client.agents.create(",
               "await client.interactions.createWithAgent(", "await client.agents.delete("),
    "auth_tokens": ("await client.authTokens.create(", "tokenFromServer = token.name", "client.close()"),
}


def workflow(text, parts):
    text = re.sub(r"(?m)^\s*//.*$", "", text)
    if not re.search(r"\bmain\s*\(", text):
        return False
    for part in parts:
        _, found, text = text.partition(part)
        if not found:
            return False
    return True


def validate_examples():
    for index in ("README.md", "llms.txt"):
        text = (PACKAGE / index).read_text()
        for example in (PACKAGE / "example").glob("*.dart"):
            check(f"example/{example.name})" in text, (index, example.name))
    for name, sequence in WORKFLOWS.items():
        text = (PACKAGE / f"example/{name}_example.dart").read_text()
        if name == "auth_tokens":
            for message in re.findall(r"\bprint\s*\((.*?)\)", text, re.S):
                check(re.fullmatch(r"'[^'$]*'", message.strip()), "Only print literal token status")
        check(workflow(text, sequence), name)
        check(not workflow(text.replace(sequence[0], ""), sequence), ("negative", name))
        for other in WORKFLOWS:
            if other != name:
                check(not workflow(text, WORKFLOWS[other]), ("swapped", name, other))
    print(len(WORKFLOWS), "example sequences with removal and swap controls")


def validate_skips():
    tests = {str(p.relative_to(PACKAGE)): set(re.findall(r"\w+", p.read_text()))
             for p in (PACKAGE / "test/unit").rglob("*_test.dart")}
    evidence = []
    references = {(spec, key): path for spec, key, _, path in rows("skip-evidence.jsonl")}
    for skill in ("openapi", "websocket"):
        manifest = read(PACKAGE / f".agents/skills/{skill}-googleai/config/manifest.json")
        for key, entry in manifest["types"].items():
            if entry["kind"] != "skip":
                continue
            check(entry["note"] and "acknowledged" in entry["tags"], key)
            symbol = entry.get("dart_class")
            fixture = None
            if symbol:
                check(symbol in (PACKAGE / entry["file"]).read_text(), key)
                fixture = references[entry.get("spec", "main"), key]
                check(symbol in tests[fixture], ("missing test reference", key))
            evidence.append([entry.get("spec", "main"), key, symbol, fixture])
    check(sorted(evidence) == rows("skip-evidence.jsonl"), "skip evidence changed")
    print(len(evidence), "acknowledged skips,", sum(bool(e[2]) for e in evidence), "named symbols")


if __name__ == "__main__":
    validate_inventory()
    validate_examples()
    validate_skips()
