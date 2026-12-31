"""Drift-sensitive reviews for schema and grouped SDK comparison heuristics."""
from __future__ import annotations

from collections import defaultdict
from dataclasses import asdict
from hashlib import sha256
import json
import re

from .config import ToolkitError
from .evidence import mapping, names, settings
from .reviews import _digest


def _unique(items):
    result = {}
    for key, value in items:
        if key in result:
            raise ToolkitError(f"Duplicate audit review key {key}")
        result[key] = value
    return result


def _read(config, spec):
    pins = mapping(settings(config, spec), "reviewed_audits")
    if set(pins) != {"schema", "reference"}:
        raise ToolkitError("Expected schema and reference audit pins")
    path = config.config_dir.parent / "references/audit_reviews.json"
    try:
        data = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=_unique)
    except (OSError, ValueError) as exc:
        raise ToolkitError(f"Cannot read audit evidence at {path}") from exc
    if not isinstance(data, dict) or set(data) != {"files", "schema", "methods", "types"}:
        raise ToolkitError("Invalid audit review sections")
    for section in ("schema", "methods", "types"):
        rows = mapping(data, section)
        if not rows or any(not isinstance(value, str) or not value.strip() for value in rows.values()):
            raise ToolkitError(f"Expected audit explanations for {section}")
    return data, pins


def fingerprint(config, spec, payload, data, check, inventory=None):
    """Cover indirect codecs, public exports, evidence, and full upstream identities."""
    root = config.package_root
    files = names(data["files"], "audit files")
    if not any(f.startswith("test/unit/") and f.endswith("_test.dart") for f in files):
        raise ToolkitError("Audit review requires unit fixtures")
    inputs = {}
    # Class discovery and barrel exports are package-wide, including files
    # without manifest entries. Fingerprint their paths as well as contents.
    sources = [p.relative_to(root).as_posix() for p in (root / "lib").rglob("*.dart")]
    for name in files + sources:
        path = (root / name).resolve()
        if (not name.startswith(("lib/", "test/unit/", "specs/")) or ".." in name.split("/")
                or not path.is_relative_to(root) or not path.is_file()):
            raise ToolkitError(f"Missing or invalid audit evidence {name}")
        inputs[name] = sha256(path.read_bytes()).hexdigest()
    audit = config.specs[spec].audit
    bindings = {k: asdict(e) for k, e in config.manifest.types.items() if e.spec == spec}
    common = [spec, payload, bindings, inputs, files]
    if check == "schema":
        coverage = config.manifest.coverage
        return _digest([*common, audit.schema_aliases, audit.excluded_schemas,
                        coverage.get("excluded_paths"), coverage.get("excluded_tags"), data["schema"]])
    return _digest([*common, asdict(audit.reference_impl), inventory, data["methods"], data["types"]])


def _stale(result, check, reason):
    result["issues"].append(dict(check=check, name="reviewed_audits", level="error", message=reason))


def schema(config, spec, payload, result, compared, full):
    if not settings(config, spec).get("reviewed_audits"):
        return
    data, pins = _read(config, spec)
    rows = data["schema"]
    if fingerprint(config, spec, payload, data, "schema") != pins["schema"]:
        _stale(result, "schema", "Schema audit inputs or evidence changed")
        return
    actual = defaultdict(list)
    for issue in result["issues"]:
        actual[issue["name"]].append(issue)
    reviewed = []
    remaining = []
    for key in sorted(rows if full else rows.keys() & compared.keys()):
        # Bind the complete message and the auditor's actual chosen model,
        # including its file and observed field set, even under scope filters.
        digest, separator, explanation = rows[key].partition(" ")
        findings = actual.pop(key, [])
        if (len(findings) != 1 or findings[0]["level"] != "warning" or not separator
                or not explanation.strip() or digest != _digest([findings[0], compared.get(key)])):
            remaining.extend(findings)
            remaining.append(dict(check="schema", name=key, level="error",
                                  message="Reviewed schema audit finding changed"))
        else:
            reviewed.append({**findings[0], "reason": explanation})
    result["issues"] = remaining + [i for group in actual.values() for i in group]
    result["reviewed_issues"] = reviewed
    result["evidence_files"] = data["files"]


def reference(config, spec, result, resources, types, candidates):
    if not settings(config, spec).get("reviewed_audits"):
        return
    data, pins = _read(config, spec)
    if result["mode"] != "grouped" or not re.fullmatch("[0-9a-f]{40}", result["ref"]):
        _stale(result, "reference", "Reference reviews require a pinned grouped adapter")
        return
    methods = result["missing_methods"]
    keys = [g["resource"] + "." + method for g in methods for method in g["methods"]]
    inventory = [{k: sorted(v) for k, v in resources.items()}, sorted(types), candidates]
    payload = json.loads(config.canonical_spec_path(spec).read_text(encoding="utf-8"))
    if (len(keys) != len(set(keys)) or set(keys) != data["methods"].keys()
            or sorted(data["types"]) != result["missing_types"]
            or fingerprint(config, spec, payload, data, "reference", inventory) != pins["reference"]):
        _stale(result, "reference", "Reference inventory, adapter, evidence or diagnostics changed")
        return
    # Only comparison warnings created by this invocation are candidates.
    # Keep extraction errors and source availability warnings untouched.
    result["reviewed_issues"] = candidates
    result["method_reviews"] = data["methods"]
    result["type_reviews"] = data["types"]
    result["evidence_files"] = data["files"]
    result["issues"] = result["issues"][:len(result["issues"]) - len(candidates)]
    result["warning_count"] = sum(i["level"] == "warning" for i in result["issues"])
