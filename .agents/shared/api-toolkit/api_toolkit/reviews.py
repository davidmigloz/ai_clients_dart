"""Evidence for reviewed differences between flat model conventions and wire codecs.

Only specific, declaration-local heuristics are eligible. Coverage, selection,
enum values, endpoint checks and other implementation errors remain blocking.
"""
from __future__ import annotations

from collections import defaultdict
from dataclasses import asdict
from hashlib import sha256
import json
import re

from .config import ToolkitError
from .evidence import mapping, names, settings


def rule_for(message, entry):
    """Match the exact direction and entire set of affected members."""
    if message == f"No spec fields found for '{entry.schema_name}'":
        return "non-object"
    if message == "Enum fallback value ('unknown' or 'unspecified') not found":
        return "fallback"
    for pattern, kind in (
        (r"Missing property '([^']+)'", "property"),
        (r"Property '([^']+)' is required in spec but nullable in Dart", "nullable"),
        (r"Missing (fromJson|toJson|copyWith) implementation", "method"),
    ):
        if match := re.fullmatch(pattern, message):
            return f"{kind}:{match[1]}"
    match = re.fullmatch(r"(fromJson|toJson|copyWith) does not reference all expected fields: (.+)", message)
    if match:
        return f"{match[1]}:{match[2]}"
    return None


def _digest(value):
    return sha256(json.dumps(value, sort_keys=True).encode()).hexdigest()


class ReviewInputs:
    """Cache per-node hashes while walking cyclic local dependency graphs."""

    def __init__(self, config, payload):
        self.config = config
        self.schemas = payload.get("components", {}).get("schemas", {})
        self.nodes = {}

    def _node(self, name):
        if name in self.nodes:
            return self.nodes[name]
        if name.startswith(("lib/", "test/")):
            path = self.config.package_root / name
            source = self._read(name, name.split("/")[0])
            children = set()
            for uri in re.findall(r"""(?m)^\s*(?:import|export|part(?: of)?)\s+['"]([^'"]+\.dart)['"]""", source):
                prefix = f"package:{self.config.package.name}/"
                # Fixture helpers use relative imports. Do not bind a fixture
                # importing the public barrel to every file in the SDK.
                if name.startswith("test/") and ":" in uri:
                    continue
                if uri.startswith(prefix):
                    children.add("lib/" + uri[len(prefix):])
                elif ":" not in uri:
                    child = (path.parent / uri).resolve()
                    if not child.is_relative_to(self.config.package_root):
                        raise ValueError(f"Local import escapes package in {name}")
                    child_name = child.relative_to(self.config.package_root).as_posix()
                    if not child_name.startswith(("lib/", "test/")):
                        raise ValueError(f"Unexpected local import in {name}")
                    children.add(child_name)
        else:
            from .operations import _iter_schema_refs

            source = self.schemas.get(name)
            children = _iter_schema_refs(source)
        self.nodes[name] = _digest(source), children
        return self.nodes[name]

    def _read(self, name, directory):
        root = self.config.package_root
        path = (root / name).resolve()
        if not path.is_relative_to(root / directory) or not path.is_file():
            raise ValueError(f"Missing or invalid {directory} evidence: {name}")
        return path.read_text(encoding="utf-8")

    def digest(self, file, group, reasons, entries, *, dependencies=()):
        tests = names(group.get("tests"), file)
        if not tests or not all(path.endswith("_test.dart") for path in tests):
            raise ToolkitError(f"Expected unit fixtures for {file}")
        for test in tests:
            if not test.startswith("test/unit/") or ".." in test.split("/"):
                raise ToolkitError(f"Expected package-relative unit test: {test}")
        inputs = {}
        pending = {file, *tests, *dependencies}
        bindings = {}
        used = {}
        for key, rules in group["models"].items():
            entry = entries[key]
            bindings[key] = asdict(entry)
            pending.update((entry.file, entry.schema_name))
            for reason in rules.values():
                used[reason] = reasons[reason]
        while pending:
            name = pending.pop()
            inputs[name], children = self._node(name)
            pending.update(children - inputs.keys())
        return _digest([inputs, bindings, group["models"], used, tests])


def classify(config, spec, payload, selected, full, issues):
    review = mapping(settings(config, spec), "reviewed_models")
    if not review:
        return issues, []
    if set(review) != {"reasons", "sources"} or config.manifest.surface != "openapi":
        raise ToolkitError("Invalid reviewed_models configuration")
    reasons = mapping(review, "reasons")
    sources = mapping(review, "sources")
    if not sources or not all(isinstance(s, str) and s.strip() for s in reasons.values()):
        raise ToolkitError("Expected reviewed sources and nonempty reasons")
    entries = {key: entry for key, entry in config.manifest.types.items() if entry.spec == spec}
    active = {entry.key for entry in selected}
    inputs = ReviewInputs(config, payload)
    by_owner = defaultdict(list)
    for issue in issues:
        if issue["level"] == "error":
            by_owner[issue["name"]].append(issue)
    accepted = {}
    failures = []
    for file in sorted(sources):
        group = mapping(sources, file)
        models = mapping(group, "models")
        if set(group) != {"sha256", "tests", "models"} or not models or not file.startswith("lib/"):
            raise ToolkitError(f"Invalid reviewed group for {file}")
        if not full and not active.intersection(models):
            continue
        try:
            for key in models:
                rules = mapping(models, key)
                if not rules or any(not isinstance(r, str) or r not in reasons for r in rules.values()):
                    raise ToolkitError(f"Missing review reasons for {key}")
                if key not in entries or entries[key].file != file:
                    raise ValueError(f"Missing reviewed binding {key}")
            if inputs.digest(file, group, reasons, entries) != group["sha256"]:
                raise ValueError("Reviewed schema, binding, Dart source or fixture changed")
        except (ValueError, OSError) as exc:
            failures.append(dict(level="error", name=spec, file=file, message=str(exc)))
            continue
        for key, rules in models.items():
            if not full and key not in active:
                continue
            actual = by_owner[key]
            found = [rule_for(issue["message"], entries[key]) for issue in actual]
            if (len(found) != len(rules) or set(found) != set(rules)
                    or any(issue.get("file") != file for issue in actual)):
                failures.append(dict(level="error", name=key, file=file, message="Reviewed model diagnostics changed"))
                continue
            accepted[key] = (rules, group["tests"])
    remaining, reviewed = [], []
    for issue in issues:
        if issue["level"] == "error" and issue["name"] in accepted:
            rules, tests = accepted[issue["name"]]
            rule = rule_for(issue["message"], entries[issue["name"]])
            reason = rules[rule]
            reviewed.append({**issue, "basis": reason, "reason": reasons[reason], "tests": tests})
        else:
            remaining.append(issue)
    return remaining + failures, reviewed


def advisory_rule(check, issue):
    """Readable identity. The digest also binds the full message and severity."""
    message = issue["message"]
    level = issue["level"]
    if check == "consistency":
        match = re.fullmatch(r"Field '(\w+)' has inconsistent (types|nullability): .+", message)
        if level == "warning" and match:
            return f"{match[2]}:{match[1]}"
        return None
    if level == "warning":
        method = re.fullmatch(r"(operator ==|hashCode|toString) does not reference all expected fields: .+", message)
        if method:
            return method[1]
        union = re.fullmatch(r"Spec union '([^']+)' has member '([^']+)' not in '[^']+' discriminator mapping", message)
        if union:
            return f"dispatch:{union[1]}:{union[2]}"
    if level in {"warning", "info"}:
        prop = re.fullmatch(r"Property '([^']+)' (.+)", message)
        if prop:
            if level == "info" and prop[2] == "is optional in spec but non-nullable in Dart":
                return f"optional:{prop[1]}"
            if prop[2].startswith(("is typed as '", "generic parameter mismatch: ", "item type is '")):
                return f"type:{prop[1]}"
    return None


def advisory_digest(inputs, check, key, rules, tests, reasons, entries, participants, issues, related):
    """Pin all peers, even those not named in the current mismatch."""
    owners = {key, *participants.get(key, [])}
    group = {"tests": tests, "models": {name: {} for name in owners}}
    group["models"][key] = rules
    # Some alphabetically matched unions are owned by another decoder.
    # Include the exact spec union and its actual codec in the review.
    deps = set(related)
    for rule in rules:
        if rule.startswith("dispatch:"):
            deps.add(rule.split(":")[1])
    bound = inputs.digest(entries[key].file, group, reasons, entries, dependencies=deps)
    rows = sorted((i["level"], i.get("file"), i["message"]) for i in issues)
    return _digest([check, key, bound, rows, related])


def advisories(config, spec, payload, check, active, full, issues, participants):
    """Separate reviewed advisory diagnostics without touching other checks."""
    review = mapping(settings(config, spec), "reviewed_advisories")
    if not review:
        return issues, []
    if config.manifest.surface != "openapi" or set(review) != {"reasons", "fixtures", "implementation", "consistency"}:
        raise ToolkitError("Invalid reviewed_advisories configuration")
    reasons = mapping(review, "reasons")
    fixtures = mapping(review, "fixtures")
    records = mapping(review, check)
    if not all(isinstance(s, str) and s.strip() for s in reasons.values()):
        raise ToolkitError("Expected nonempty advisory reasons")
    entries = {key: entry for key, entry in config.manifest.types.items() if entry.spec == spec}
    inputs = ReviewInputs(config, payload)
    by_owner = defaultdict(list)
    for issue in issues:
        if advisory_rule(check, issue):
            by_owner[issue["name"]].append(issue)
    accepted = {}
    failures = []
    for key in sorted(records):
        if not full and key not in active:
            continue
        record = mapping(records, key)
        rules = mapping(record, "rules")
        if (set(record) - {"rules", "sha256", "related"} or not rules
                or any(not isinstance(r, str) or r not in reasons for r in rules.values())):
            raise ToolkitError(f"Invalid advisory review for {key}")
        related = names(record.get("related", []), key)
        if any(not path.startswith("lib/") or not path.endswith(".dart") or ".." in path.split("/") for path in related):
            raise ToolkitError(f"Expected package Dart sources for {key}")
        actual = by_owner[key]
        found = [advisory_rule(check, issue) for issue in actual]
        try:
            if key not in entries:
                raise ValueError("Missing reviewed binding")
            file = entries[key].file
            if (len(found) != len(rules) or set(found) != set(rules)
                    or any(issue.get("file") != (file if check == "implementation" else None) for issue in actual)):
                raise ValueError("Reviewed advisory diagnostics changed")
            tests = names(fixtures.get(file), file)
            digest = advisory_digest(inputs, check, key, rules, tests, reasons, entries, participants, actual, related)
            if digest != record.get("sha256"):
                raise ValueError("Reviewed advisory schema, binding, diagnostic, source or fixture changed")
        except (ValueError, OSError) as exc:
            failures.append(dict(level="error", name=key, message=str(exc)))
            continue
        accepted[key] = (rules, tests)
    remaining, reviewed = [], []
    for issue in issues:
        rule = advisory_rule(check, issue)
        if rule and issue["name"] in accepted:
            rules, tests = accepted[issue["name"]]
            basis = rules[rule]
            reviewed.append({**issue, "basis": basis, "reason": reasons[basis], "tests": tests})
        else:
            remaining.append(issue)
    return remaining + failures, reviewed
