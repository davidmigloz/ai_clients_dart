"""Verify the frozen December inventory and its public Dart evidence from repo root."""
import csv
import hashlib
import io
import json
import re
import runpy
import subprocess
import sys
import tempfile
from functools import lru_cache
from pathlib import Path

from inventory import BASE, HERE, ROOT, baseline, rebuild

PACKAGE = Path(ROOT)
CONFIG = ".agents/skills/openapi-anthropic/config/"
PREVIOUS = runpy.run_path(str(HERE.parent / "api-alignment-2026-11-11/reconcile_inventory.py"))
# Freeze the reviewed assignments independently of the files under test.
DIGESTS = {
    "routes.tsv": "790632738d627ef2d2cb15c83f51ffd012c274bae209f52c72b7904203e4face",
    "schemas.tsv": "9a18623caabc293c9a3acd2e45e7f1374cd912eae8931213b3df3edf90431684",
}


def check(condition, name):
    if not condition:
        raise ValueError(name)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def table(name, raw):
    rows = list(csv.DictReader(io.StringIO(raw.decode()), delimiter="\t"))
    keyed = {next(iter(row.values())): row for row in rows}
    check(len(keyed) == len(rows), f"duplicate identity in {name}")
    check(sha(raw) == DIGESTS[name], f"changed evidence in {name}")
    return keyed


def evidence(name):
    raw = (HERE / name).read_bytes()
    rows = table(name, raw)
    lines = raw.splitlines(keepends=True)
    # Swap the assignments without changing the identities or the coverage count.
    a, b = [line.split(b"\t", 1) for line in lines[1:3]]
    swapped = [a[0] + b"\t" + b[1], b[0] + b"\t" + a[1]]
    for mutation in [lines[:-1], lines[:1] + swapped + lines[3:]]:
        try:
            table(name, b"".join(mutation))
        except ValueError:
            continue
        raise ValueError(f"accepted invalid {name}")
    return rows


@lru_cache(None)
def source(path):
    return (PACKAGE / path).read_text()


class Worktree:
    def read(self, path):
        return source(path).encode()


def verify_routes(plan, routes, doc):
    guide = {r["identity"] for r in plan if r["group"] == "HTTP"}
    operations = {r["identity"] for r in plan if r["group"] == "endpoints"}
    check(routes.keys() == guide | operations, "route coverage")
    for op, row in routes.items():
        verb, path = op.split()
        owner, method = row["owner"], row["method"]
        text = source(row["source"])
        fixtures = row["tests"].split(",")
        bodies = [source(f) for f in fixtures]
        check(any(re.search(r"\." + method + r"\s*\(", body) for body in bodies), op)
        matches = []
        for match in PREVIOUS["SIGNATURE"].finditer(text):
            if match[2] != method:
                continue
            enclosing = re.findall(r"^(?:[a-z]+ )*(?:class|extension) (\w+)", text[:match.start()], re.M)
            if enclosing and enclosing[-1] == owner:
                matches.append(match)
        check(len(matches) == 1, (op, owner, method))
        if op in guide:
            line = text.count("\n", 0, matches[0].start()) + 1
            decl = dict(line=line, file=row["source"], symbol=method)
            check(PREVIOUS["http_only_wire_evidence"](Worktree(), decl, fixtures, verb, path), op)
        if row["disposition"] == "workspace successor":
            check("**Deprecated.**" in doc["paths"][path][verb.lower()]["description"], op)
            successor = routes[op.replace("/organizations/tunnels", "/tunnels")]
            check(all(row[k] == successor[k] for k in ("owner", "method", "source", "tests")), op)
        else:
            check(row["disposition"] == "direct" and "/organizations/tunnels" not in path, op)


def schema_uses(doc):
    """Trace schema references from each exact operation, including shared responses."""
    uses = {}

    def visit(value):
        if isinstance(value, list):
            for item in value:
                visit(item)
        if isinstance(value, dict):
            ref = value.get("$ref")
            if ref and ref not in seen:
                seen.add(ref)
                _, _, group, name = ref.split("/")
                if group == "schemas":
                    uses.setdefault(name, set()).add(operation)
                visit(doc["components"][group][name])
            for item in value.values():
                visit(item)

    for path, methods in doc["paths"].items():
        for verb, body in methods.items():
            operation = verb.upper() + " " + path
            seen = set()
            visit(body)
    return uses


def wire_shape(schema):
    if schema is None:
        return "removed"
    if "properties" in schema:
        return ",".join(sorted(schema["properties"])) or "{}"
    if "enum" in schema:
        return "enum"
    if "oneOf" in schema or "anyOf" in schema:
        return "union"
    return schema.get("type") or "value"


def verify_schemas(plan, routes, schemas, types, doc):
    check(schemas.keys() == {r["identity"] for r in plan if r["group"] == "schemas"}, "schema coverage")
    uses = schema_uses(doc)
    for name, row in schemas.items():
        check(row["wire"] == wire_shape(doc["components"]["schemas"].get(name)), name)
        symbol = row["symbol"]
        check(symbol in PREVIOUS["DECLARATION"].findall(source(row["source"])), (name, symbol))
        if row["manifest"] != "-":
            item = types[row["manifest"]]
            check(item.get("schema", row["manifest"]) == name, name)
            check((item["kind"], item["dart_class"], item["file"]) ==
                  (row["kind"], symbol, row["source"]), name)
        else:
            check(row["kind"] == "shared", name)
        via, anchor = row["evidence"], row["anchor"]
        if via in routes:
            check(via in uses.get(name, set()), (name, via))
            check((anchor, row["tests"]) == (routes[via]["method"], routes[via]["tests"]), name)
        elif via == "symbol":
            check(anchor == symbol, name)
        else:
            check(via in {"target", "shared error", "dispatch", "successor"}, name)
        fixtures = [source(f) for f in row["tests"].split(",")]
        check(any(re.search(r"\b" + anchor + r"\b", text) for text in fixtures), (name, anchor))


def verify_webhooks(doc, schemas):
    wire = source(PREVIOUS["WEBHOOK"])
    tests = source("test/unit/models/managed_agents/webhook_identifiers_test.dart")
    dispatch = {}
    for match in re.finditer(r"((?:'[^']+'\s*(?:\|\|\s*)?)+)=>\s*(\w+)\.fromJson\(", wire):
        for event in re.findall(r"'([^']+)'", match[1]):
            dispatch[event] = match[2]
    models = {v.get("properties", {}).get("type", {}).get("const"): schemas[k]["symbol"]
              for k, v in doc["components"]["schemas"].items() if "Webhook" in k}
    for event in doc["webhooks"]:
        symbol = models[event]
        check(dispatch[event] == symbol, event)
        check(re.search(re.escape(symbol + ".fromJson,") + r"\s*'" + re.escape(event) + "'", tests), event)


def verify_pins(data):
    meta = json.loads(source("specs/spec_metadata.json"))["specs"]["main"]
    spec = json.loads(source(CONFIG + "specs.json"))["specs"]["main"]
    old = baseline("specs/spec_metadata.json")["specs"]["main"]
    history = old.pop("version_history")
    old["version"] = old.pop("current_version")
    old["fetched_at"] = old.pop("last_fetched")
    old["pinned_hash"] = baseline(CONFIG + "specs.json")["specs"]["main"]["pinned_hash"]
    check(meta["version_history"] == [old] + history, "archived metadata")
    info = json.loads(data)["info"]
    check(meta["title"] == info["title"], "current spec title")
    check(meta["current_version"] == info.get("version", "unknown"), "current spec version")
    check(sha(data) == spec["pinned_hash"] == meta["file_sha256"], "snapshot")
    check(meta["source_sha256"] == "f97025a5d75583b8fea934f586e3a8ab2be6c82fc79fb0aad705a8f2996e4141", "gzip")
    bundles = meta["source_bundles"]
    check(spec["audit"]["reference_impl"]["ref"] == bundles["python"]["ref"], "adapter")
    check(set(bundles) == {"python", "typescript", "rust"}, "SDK pins")
    for sdk, bundle in bundles.items():
        check(bundle["ref"] in (HERE / "README.md").read_text(), sdk)
        check(bundle["file_sha256"] == sha(data) and bundle["source_sha256"] == meta["source_sha256"], sdk)
        check(bundle["url"].endswith("/" + bundle["ref"] + "/scripts/mock-spec.json.gz"), sdk)


def consumer(routes, schemas):
    names = {r["owner"] for r in routes.values()} | {r["symbol"] for r in schemas.values()}
    # A named extension needs an explicit receiver, unlike a Type literal.
    names.remove("CurrentProfileActions")
    with tempfile.NamedTemporaryFile(dir=PACKAGE / "test", suffix=".dart", mode="w") as program:
        program.write("import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart' as sdk;\n")
        program.write("final types = <Type>[\n" + "".join(f"sdk.{s},\n" for s in sorted(names)) + "];\n")
        program.write("Object actions(sdk.CurrentUserProfilesResource r) => sdk.CurrentProfileActions(r).createEnrollmentUrl;\n")
        program.flush()
        subprocess.run(["dart", "analyze", "--fatal-infos", program.name], check=True)
    print(len(names), "types and one extension")


def main():
    data = (PACKAGE / "specs/openapi.yaml").read_bytes()
    verify_pins(data)
    doc = json.loads(data)
    out = io.StringIO()
    rebuild(data, json.loads(Path(sys.argv[1]).read_text())["diff"], out)
    check(out.getvalue() == (HERE / "inventory.tsv").read_text(), "inventory drift from " + BASE)
    plan = list(csv.DictReader(io.StringIO(out.getvalue()), delimiter="\t", quoting=csv.QUOTE_NONE))
    routes, schemas = evidence("routes.tsv"), evidence("schemas.tsv")
    types = json.loads(source(CONFIG + "manifest.json"))["types"]
    def skips(entries):
        return {k for k, v in entries.items() if v["kind"] == "skip"}
    check(skips(types) == skips(baseline(CONFIG + "manifest.json")["types"]), "skip drift")
    check(all(types[k]["note"] and types[k]["dart_class"] and source(types[k]["file"])
              for k in skips(types)), "missing skip evidence")
    verify_routes(plan, routes, doc)
    verify_schemas(plan, routes, schemas, types, doc)
    verify_webhooks(doc, schemas)
    consumer(routes, schemas)
    print(len(plan), "inventory rows verified including", len(routes), "routes and", len(schemas), "schemas")


if __name__ == "__main__":
    main()
