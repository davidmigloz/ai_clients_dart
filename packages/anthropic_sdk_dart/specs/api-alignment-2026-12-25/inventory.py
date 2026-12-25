"""Rebuild the December plan from the frozen baseline, bundle and toolkit review."""
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

BASE = "b88da47511b49bc96400facaa6cac0429dcd58a9"
ROOT = "packages/anthropic_sdk_dart/"
HERE = Path(__file__).parent


def baseline(path):
    return json.loads(subprocess.check_output(["git", "show", BASE + ":" + ROOT + path]))


def changes(a, b, path=""):
    if a == b:
        return []
    if isinstance(a, dict) and isinstance(b, dict):
        return [v for k in sorted(a.keys() | b.keys())
                for v in (changes(a[k], b[k], path + "/" + k) if k in a and k in b
                          else [("+" if k in b else "-") + path + "/" + k])]
    return [path]


def owner(n):
    if re.search("Webhook|Deleted|Delete.*Response|DeleteSessionResource", n):
        return 738
    if re.search("ManagedAgent|Environment|Dream|Vault|Session|Deployment|MemoryStore", n):
        return 737
    if re.search("WaitTool|ToolResult|ToolUse|ModelCapabilities|ToolSearch|AsyncTool|MCP", n):
        return 736
    if re.search("Message|Stop|Thinking|Resum|Refusal|ContentBlock|BillingPolicy|Skill|FileMetadata|ModelId|TokenCount|Incomplete|Delta|AnthropicBeta|ErrorResponse", n):
        return 735
    return 739


old = baseline("specs/openapi.yaml")
data = Path(sys.argv[1]).read_bytes()
if hashlib.sha256(data).hexdigest() != "eaba596189c7daf09d813ead9fe7f292bbebc4b4da24c934320d79beba28c456":
    raise ValueError("wrong December candidate")
new = json.loads(data)
review = json.loads(Path(sys.argv[2]).read_text())["diff"]
prior = baseline("specs/api-alignment-2026-11-11/reconciliation-evidence.json")["route_evidence"]
manifest = baseline(".agents/skills/openapi-anthropic/config/manifest.json")["types"]
mapping = {m.get("schema", k): k for k, m in manifest.items()}


def flatten(doc):
    return {m.upper() + " " + p: o for p, methods in doc["paths"].items()
            for m, o in methods.items()}


def rows(a, b, mode):
    norm = {}
    for status, items in review.get(mode, {}).items():
        for item in items:
            obj = item.get("endpoint", item.get("schema", item)) if status == "modified" else item
            name = obj["name"] if mode == "schemas" else obj["method"].upper() + " " + obj["path"]
            norm[name] = status
    for name in sorted(a.keys() | b.keys()):
        delta = ("added" if name not in a else "removed" if name not in b
                 else "modified" if a[name] != b[name] else "same")
        fields = changes(a[name], b[name]) if delta == "modified" else []
        if mode == "endpoints":
            wire = name.split("?")[0]
            key = wire if wire in prior else "-"
            issue = (739 if re.search("/(organizations|user_profiles|compliance)(/|$)", wire)
                     else 735 if re.search("/(messages|files|models|skills)(/|$)", wire) else 737)
        elif mode == "schemas":
            key = mapping.get(name, "-")
            issue = owner(name)
        else:
            issue, key = (738 if mode == "webhooks" else 740), "-"
        yield [name, delta, norm.get(name, "same" if mode in review else "n/a"),
               issue, key, json.dumps(fields, separators=(",", ":"))]
    if norm.keys() - (a.keys() | b.keys()):
        raise ValueError(norm.keys() - (a.keys() | b.keys()))


def rest(doc):
    return {**{k: v for k, v in doc.items() if k not in ("paths", "webhooks", "components")},
            **{"components/" + k: v for k, v in doc["components"].items() if k != "schemas"}}


with (HERE / "inventory.tsv").open("w") as out:
    print("group", "identity", "raw", "toolkit", "issue", "baseline_key", "changed_paths", sep="\t", file=out)
    for group, select in (("endpoints", flatten), ("schemas", lambda d: d["components"]["schemas"]),
                          ("webhooks", lambda d: d["webhooks"]), ("other", rest)):
        for row in rows(select(old), select(new), group):
            print(group, *row, sep="\t", file=out)
    for row in baseline("specs/api-alignment-2026-11-11/inventory.json")["http_only"]:
        name = row["method"] + " " + row["path"]
        print("HTTP", name, "recheck", "n/a", 739 if "compliance" in name else 740,
              name if name in prior else "-", "[]", sep="\t", file=out)
