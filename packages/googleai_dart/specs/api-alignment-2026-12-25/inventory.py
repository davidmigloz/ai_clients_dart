"""Rebuild the frozen plan from a repository checkout and the capture directory."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

BASE = "b88da47511b49bc96400facaa6cac0429dcd58a9"
here = Path(__file__).resolve().parent
raw = Path(sys.argv[1])


def original(path):
    return subprocess.check_output(["git", "show", f"{BASE}:packages/googleai_dart/{path}"])


def digest(data):
    return hashlib.sha256(data).hexdigest()


def save(name, rows):
    with (here / (name + ".jsonl")).open("w") as out:
        for row in rows:
            print(json.dumps(row, sort_keys=True, separators=(",", ":")), file=out)


def diff(a, b, path=""):
    # Preserve missing vs null, array order and JSON scalar type.
    if type(a) is type(b) and isinstance(a, (dict, list)):
        if isinstance(a, list):
            a, b = dict(enumerate(a)), dict(enumerate(b))
        for key in sorted(a.keys() | b.keys()):
            p = path + "/" + str(key).replace("~", "~0").replace("/", "~1")
            if key not in a or key not in b:
                yield [p, "add" if key in b else "remove"]
            else:
                yield from diff(a[key], b[key], p)
    elif type(a) is not type(b) or a != b:
        yield [path, "replace"]


def manifest(skill):
    return json.loads(original(f".agents/skills/{skill}-googleai/config/manifest.json"))


rest = manifest("openapi")
live = manifest("websocket")
candidate = json.loads((raw / "interactions.raw.json").read_bytes())
prior = json.loads(original("specs/openapi-interactions.json"))
assert candidate == json.loads((raw / "latest-interactions.json").read_bytes())
save("delta", diff(prior, candidate))
core = json.loads(original("specs/openapi.json"))
protocol = json.loads(original("specs/live-api-schema.json"))
assert protocol == json.loads((raw / "latest-live.json").read_bytes())
assert protocol == json.loads(original("specs/live-api-schema.source.json"))
pins = {k: digest(original("specs/" + k)) for k in (
    "openapi.json", "openapi-interactions.json", "live-api-schema.json",
    "live-api-schema.source.json", "spec_metadata.json")}
for k in ("interactions.raw.json", "latest-interactions.json", "latest-live.json"):
    pins[k] = digest((raw / k).read_bytes())
for k in ("js-genai", "python-genai"):
    pins[k] = (raw / (k + ".pin")).read_text().strip()
sources = []
for k in ("sources", "more", "bidi"):
    for name, url, status, date, sha in json.loads((raw / (k + ".json")).read_text()):
        if status.startswith("200 "):
            assert digest((raw / name).read_bytes()) == sha
            sources.append([name, url, status[4:], date, sha])
save("sources", sorted(sources))
(here / "pins.json").write_text(json.dumps(pins, indent=2) + "\n")

operations, schemas = [], []
for spec, doc in [("main", core), ("interactions", candidate)]:
    baseline = core if spec == "main" else prior
    for url, verbs in sorted(doc["paths"].items()):
        for verb, op in sorted(verbs.items()):
            if verb not in ("get", "put", "post", "patch", "delete"):
                continue
            name = op["operationId"]
            route = url.split("/")[2].split(":")[0]
            owner = 757 if spec == "main" else 759
            state = "review existing"
            if url in rest["coverage"]["excluded_paths"]:
                state = "legacy ownership" if name == "TransferOwnership" else "retired PaLM"
            elif name == "ListAgents":
                state, owner = "add template query filter", 758
            elif "AgentTemplate" in name or name == "UpdateAgent":
                state, owner = "implement", 758
            elif route in ("agents", "credentials", "environments", "{api_version}"):
                owner = 758
                if spec == "main":
                    state = "use GAOS family"
            elif "AuthToken" in name or name == "CreateToken":
                owner = 760
            elif route == "dynamic":
                state = "verify models alias"
            change = "same" if baseline["paths"].get(url, {}).get(verb) == op else "delta"
            operations.append([spec, verb.upper(), url, name, change, state, owner])
    for name, obj in sorted(doc["components"]["schemas"].items()):
        matches = [(k, v) for k, v in rest["types"].items()
                   if v.get("spec", "main") == spec and v.get("schema", k) == name]
        old = baseline["components"]["schemas"].get(name)
        change = "same" if old == obj else "new" if old is None else "delta"
        owner = 757 if spec == "main" else 758 if "Agent" in name else 759
        if name.startswith("Bidi"):
            owner = 760
        schemas.append([spec, name, change, owner, sorted(obj.get("properties", {})),
                        [[k, m["kind"], m.get("dart_class"), m.get("file"), m.get("note")] for k, m in matches]])
save("operations", operations)
save("schemas", schemas)
rows = []
for direction, group in protocol["message_types"].items():
    env = protocol["envelopes"][direction]
    for key, name in env["message_keys"].items():
        rows.append([direction, key, name, group[name]["fields"], live["types"].get(name, {}).get("file")])
    for key, field in env.get("ancillary_fields", {}).items():
        rows.append([direction, key, field["type"], field, "coexists"])
for group in ("config_types", "enums", "websocket_endpoints", "voices"):
    rows.append([group, protocol[group]])
save("bidi", rows)
for spec in ("main", "interactions"):
    result = json.loads((raw.parent / "logs" / (spec + "-audit")).read_bytes())["results"]
    save(spec + "-matches", [[s["schema_name"], s["source"], s["dart_class"], s["file"],
                             s["missing_properties"]] for s in result["schema"]["schemas"]])
