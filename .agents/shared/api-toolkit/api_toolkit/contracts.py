"""Full-scope associations for carriers without a standalone Dart declaration.

A fixture link certifies the reviewed test and schema are still present. Running
the Dart unit suite is a separate gate. No executable code is loaded here.
"""
from __future__ import annotations

import json
import re
from dataclasses import asdict
from hashlib import sha256

from .config import ToolkitError
from .dart_inspect import _dart_code_and_literals
from .evidence import Declaration, _end, mapping, names, settings


def suite_digest(rule, source, schemas, entries):
    """Fingerprint the entire test (including shared helpers) and its inputs."""
    rows = []
    for key in sorted(rule["cases"]):
        entry = entries.get(key)
        rows.append([key, asdict(entry) if entry else None,
                     schemas.get(entry.schema_name if entry else key)])
    data = [{k: v for k, v in rule.items() if k != "sha256"}, source, rows]
    return sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()


def _cases(source, function):
    """Return unique, direct calls by their literal first argument."""
    code, strings = _dart_code_and_literals(source, mark_strings=True)
    literals = dict(strings)
    found = {}
    for match in re.finditer(rf"(?m)^  {function}\s*(\()\s*(@)\s*,", code):
        name = literals.get(match.start(2))
        end = _end(code, match.start(1))
        if not name or not end:
            continue
        if name in found:
            raise ToolkitError(f"Duplicate contract test {name}")
        found[name] = code[match.end():end]
    return found


def _tag(arm, schemas, field):
    """Follow local references and the single inherited positive branch."""
    seen = set()
    while "$ref" in arm or "allOf" in arm:
        if field in arm.get("properties", {}):
            return None
        if "$ref" in arm:
            ref = arm["$ref"]
            if ref in seen or not ref.startswith("#/components/schemas/"):
                return None
            seen.add(ref)
            arm = schemas.get(ref.split("/")[-1], {})
        elif arm["allOf"] and all(
            sibling.get("type") == "object" and field not in sibling.get("properties", {})
            and not sibling.keys() & {"$ref", "allOf", "anyOf", "oneOf"}
            for sibling in arm["allOf"][1:]
        ):
            arm = arm["allOf"][0]
        else:
            return None
    prop = arm.get("properties", {}).get(field, {})
    choices = prop.get("enum", [])
    return prop.get("const", choices[0] if len(choices) == 1 else None)


def _labels(body):
    """Only count literals in switch arms, including Dart logical-or patterns."""
    code, strings = _dart_code_and_literals(body, mark_strings=True)
    return {value for pos, value in strings
            if re.search(r"(?:[,{]|\|\|)\s*$", code[:pos])
            and re.match(r"@(?:\s*\|\|\s*@)*\s*=>\s*(?!\s*throw\b)", code[pos:])}


def _dispatch(config, entry, rule, schemas):
    symbol, method, field = rule
    source = config.resolve_package_path(entry.file)
    decl = Declaration(source.read_text() if source.is_file() else "", symbol)
    body = decl.method(method, factory=True)
    labels = _labels(body)
    code, _ = _dart_code_and_literals(body)
    if re.search(rf"_\s*=>\s*{re.escape(symbol)}\.fromJson\(json\)", code):
        labels.update(_labels(decl.method("fromJson", factory=True)))
    arms = schemas[entry.schema_name].get("oneOf", [])
    tags = [_tag(arm, schemas, field) for arm in arms]
    if not tags or any(not isinstance(tag, str) for tag in tags):
        return None
    if not set(tags).issubset(labels):
        return None
    return {"arms": len(tags), "distinct_tags": len(set(tags))}


def verify(config, spec, payload, coverage, discovery):
    """Partition the remaining inventory. Never count fixture links as direct."""
    suites = mapping(settings(config, spec), "contract_suites")
    if not suites:
        return []
    schemas = payload["components"]["schemas"]
    entries = {k: v for k, v in config.manifest.types.items() if v.spec == spec and v.kind == "skip"}
    errors = []
    linked, archived, carriers, dispatch = {}, {}, {}, {}
    pending = dict(coverage["unverified_skips"])
    unmatched = set(discovery["unmatched_enum_schemas"])
    for kind, rule in suites.items():
        if kind not in {"enums", "skips", "historical"} or not isinstance(rule, dict):
            raise ToolkitError(f"Invalid contract suite {kind}")
        allowed = {"cases", "sha256"}
        if kind != "historical":
            allowed.add("file")
        if kind == "skips":
            allowed.add("dispatch")
        cases = mapping(rule, "cases")
        unions = mapping(rule, "dispatch")
        if not cases or set(rule) - allowed or unions.keys() - cases.keys():
            raise ToolkitError(f"Invalid contract inventory for {kind}")
        source, calls = "", {}
        if kind != "historical":
            if not isinstance(rule.get("file"), str) or not rule["file"].strip():
                raise ToolkitError(f"Missing unit test path for {kind}")
            file = config.resolve_package_path(rule["file"])
            if not file.is_relative_to(config.package_root / "test/unit") or not file.name.endswith("_test.dart"):
                raise ToolkitError(f"Expected a unit test for {kind}")
            source = file.read_text() if file.is_file() else ""
            calls = _cases(source, "enumCase" if kind == "enums" else "test")
        digest = suite_digest(rule, source, schemas, entries)
        if digest != rule.get("sha256"):
            errors.append({"level": "error", "name": kind, "message":
                           f"Stale contract suite. Review inputs and test before recording sha256 {digest}"})
            continue
        for key, symbol in cases.items():
            body = calls.get(key, "")
            if not isinstance(symbol, str) or not re.fullmatch(r"[a-zA-Z_]\w*", symbol):
                raise ToolkitError(f"Invalid contract symbol for {key}")
            bound = re.search(rf"\b{symbol}\b", body) and not re.search(r"\bskip\s*:", body)
            if kind == "enums":
                if bound and key in unmatched:
                    carriers[key] = symbol
                    unmatched.remove(key)
                    continue
            elif key in pending and pending[key] and "acknowledged" in entries[key].tags:
                present = entries[key].schema_name in schemas
                if kind == "historical":
                    if (symbol == "absent" and not present) or (symbol == "retired" and present):
                        archived[key] = {"status": symbol, "note": pending.pop(key)}
                        continue
                elif present and bound and re.search(r"\bexpect(?:Later)?\s*\(", body):
                    if key in unions:
                        parts = names(unions[key], key)
                        if len(parts) != 3:
                            raise ToolkitError(f"Expected class, factory and discriminator for {key}")
                        counts = _dispatch(config, entries[key], parts, schemas)
                        if not counts:
                            errors.append({"level": "error", "name": key, "message": "Incomplete union dispatch"})
                            continue
                        dispatch[key] = counts
                    linked[key] = {"symbol": symbol, "file": rule["file"], "note": pending.pop(key)}
                    continue
            errors.append({"level": "error", "name": key, "message": "Invalid schema or contract fixture binding"})
    coverage.update(fixture_skips=linked, historical_skips=archived, union_dispatch=dispatch,
                    unverified_skips=pending, unverified_skip_count=len(pending))
    discovery.update(fixture_enum_carriers=carriers, unmatched_enum_schemas=sorted(unmatched))
    return errors
