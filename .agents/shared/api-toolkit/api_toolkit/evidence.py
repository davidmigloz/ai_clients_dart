"""Conservative, declaration-local evidence for the shared verifier.

These checks recognize a small subset of Dart. They never run package code.
"""
from __future__ import annotations

import json
from dataclasses import asdict
import re
from hashlib import sha256
from collections import defaultdict
from pathlib import Path

from .config import ToolkitError
from .dart_inspect import (
    _dart_code_and_literals, _dart_string_end, _decode_dart_literal, camel_case, snake_case,
)


def settings(config, spec):
    scopes = config.manifest.coverage.get("evidence", {})
    if not isinstance(scopes, dict) or set(scopes) - set(config.specs):
        raise ToolkitError("coverage.evidence must be keyed by configured spec")
    result = scopes.get(spec, {})
    if not isinstance(result, dict) or set(result) - {
        "resources", "operations", "alternatives", "fields", "global_methods", "dispatch", "value_branches", "scalar_enums", "contract_suites", "reviewed_models", "reviewed_advisories", "reviewed_audits",
    }:
        raise ToolkitError("Unknown coverage.evidence section")
    return result


def mapping(data, key):
    value = data.get(key, {})
    if not isinstance(value, dict):
        raise ToolkitError(f"Expected a mapping for {key}")
    return value


def names(value, label):
    if not isinstance(value, list) or not all(isinstance(s, str) and s.strip() for s in value):
        raise ToolkitError(f"Expected a list of names for {label}")
    if len(set(value)) != len(value):
        raise ToolkitError(f"Duplicate names for {label}")
    return value


def _end(code, start):
    """Exclusive end of a balanced block or parameter list in masked Dart."""
    depth = 1
    closing = {"(": ")", "{": "}"}[code[start]]
    for i in range(start + 1, len(code)):
        depth += (code[i] == code[start]) - (code[i] == closing)
        if not depth:
            return i + 1
    return None


class Declaration:
    def __init__(self, source, name, *, code=None):
        self.name = name
        self.source = self.code = ""
        if code is None:
            code, _ = _dart_code_and_literals(source)
        header = re.search(rf"\b(?:class|enum)\s+{re.escape(name)}\b[^;{{]*{{", code)
        if header and (end := _end(code, header.end() - 1)):
            self.source = source[header.end():end - 1]
            self.code = code[header.end():end - 1]

    def _members(self, pattern):
        for match in re.finditer(pattern, self.code):
            prefix = self.code[:match.start()]
            if prefix.count("{") == prefix.count("}") and prefix.count("(") == prefix.count(")"):
                yield match

    def accessor(self, name):
        pattern = rf"\b([A-Za-z]\w*)\s+(?:get\s+)?{re.escape(name)}\s*(?==|;|{{)"
        for match in self._members(pattern):
            prefix = re.split("[;{}]", self.code[:match.start()])[-1]
            if not re.search(r"\bstatic\b", prefix):
                return match[1]
        return None

    def method(self, name, *, factory=False):
        if factory:
            prefix = rf"\bfactory\s+{re.escape(self.name)}\."
        else:
            prefix = r"\b[\w.]+(?:<[^;{}()]+>)?\??\s+"
        for match in self._members(prefix + re.escape(name) + r"\s*\("):
            before = re.split("[;{}]", self.code[:match.start()])[-1]
            if re.search(r"\bstatic\b", before):
                continue
            start = _end(self.code, match.end() - 1)
            if not start:
                continue
            body = re.compile(r"\s*(?:(?:async|sync)\*?\s*)?(=>|\{)").match(self.code, start)
            if not body:
                continue
            if body[1] == "{":
                end = _end(self.code, body.end() - 1)
            else:
                end = self.code.find(";", body.end()) + 1
            if end:
                return self.source[body.start(1):end]
        return ""


class ClientPaths:
    """Resolve explicit client.accessor[.accessor].method paths without flattening."""
    def __init__(self, config):
        self.config = config
        self.sources = defaultdict(list)
        self.classes = {}
        self.exported = {}
        for file in sorted((config.package_root / "lib").rglob("*.dart")):
            source = file.read_text()
            for name in set(re.findall(r"\bclass\s+([A-Za-z]\w*)", source)):
                self.sources[name].append(file)

    def _exported(self, file, name, seen):
        if file in seen or not file.is_file():
            return False
        seen.add(file)
        if file in self.sources[name] and Declaration(file.read_text(), name).code:
            return True
        code, literals = _dart_code_and_literals(file.read_text())
        for export in re.finditer(r"\bexport\s+([^;]*);", code):
            paths = [s for pos, s in literals if export.start() < pos < export.end()]
            if len(paths) != 1:
                continue
            clauses = re.split(r"\b(show|hide)\b", export[1])
            if any((op == "show") != (name in re.findall(r"\w+", symbols))
                   for op, symbols in zip(clauses[1::2], clauses[2::2])):
                continue
            path = paths[0].replace(f"package:{self.config.package.name}/", "")
            base = self.config.package_root / "lib" if path != paths[0] else file.parent
            target = self.config.resolve_package_path(str(base / path))
            if self._exported(target, name, seen):
                return True
        return False

    def _class(self, name):
        if name not in self.classes:
            found = [Declaration(file.read_text(), name) for file in self.sources[name]]
            found = [item for item in found if item.code]
            self.classes[name] = found[0] if len(found) == 1 else None
        return self.classes[name]

    def resolve(self, target, *, routes=False, dispatch=()):
        if not isinstance(target, str) or not re.fullmatch(r"[a-zA-Z]\w*(?:\.[a-zA-Z]\w*)+", target):
            raise ToolkitError(f"Expected a public client method path, got {target!r}")
        root, *parts, method = target.split(".")
        barrel = self.config.resolve_package_path(self.config.package.barrel_file)
        if root not in self.exported:
            self.exported[root] = self._exported(barrel, root, set())
        if not self.exported[root]:
            return ""
        current = self._class(root)
        for part in parts:
            if not current or not (child := current.accessor(part)):
                return ""
            current = self._class(child)
        body = current.method(method) if current else ""
        return set(_routes(body, current, dispatch)) if routes else body


def _uri(expression, declaration, constants):
    """Recognize path templates, named constants and one-segment path helpers."""
    if expression in constants:
        return constants[expression]
    if expression[:1] in ("'", '"'):
        path = expression[1:-1]
        if "{" in re.sub(r"\$\{[^}]+\}", "", path):
            return ""
    else:
        path = "${" + expression + "}"

    def interpolate(match):
        value = match[1] or match[2]
        if value in constants:
            return constants[value]
        # An encoded identifier, optionally with its validation label.
        encoded = re.fullmatch(r"""(?:Uri\.encodeComponent|\w+PathId)\((\w+)(?:, ['"]\1['"])?\)""", value)
        if encoded:
            return "{" + snake_case(encoded[1]) + "}"
        helper = re.fullmatch(r"(\w+)\((\w+)\)", value)
        if helper:
            body = declaration.method(helper[1])
            code, _ = _dart_code_and_literals(body, mark_strings=True)
            returns = list(re.finditer(r"\breturn\s+", code))
            if len(returns) == 1:
                literal = body[returns[0].start() + len("return"):].strip()
                template = re.fullmatch(r"""['"]\$(\w+)/\$\{Uri\.encodeComponent\(\w+\)\}['"];\s*\}""", literal)
                parameter = re.search(rf"\b{re.escape(helper[1])}\s*\(\s*String\s+(\w+)\s*\)", declaration.code)
                if (template and parameter and template[1] in constants
                        and f"Uri.encodeComponent({parameter[1]})" in literal
                        and not re.search(rf"\b(?:{template[1]}|{parameter[1]})\s*=(?!=|>)", code)):
                    return constants[template[1]] + "/{" + snake_case(helper[2]) + "}"
        if re.fullmatch(r"[a-zA-Z]\w*", value):
            return "{" + snake_case(value) + "}"
        return "$"

    rendered = re.sub(r"\$\{([^}]+)\}|\$(\w+)", interpolate, path)
    return rendered if rendered.startswith("/") and _decode_dart_literal(rendered, False) == rendered else ""


def _routes(body, declaration, dispatch):
    """Read adjacent verb and URI arguments of the same call."""
    if not body:
        return
    constants = {}
    for match in declaration._members(r"\bconst\s+(?:String\s+)?(\w+)\s*="):
        value = declaration.source[match.end():].split(";", 1)[0].strip()
        if re.fullmatch(r"""['"]/[^'"${}\\]+['"]""", value):
            constants[match[1]] = value[1:-1]
    code, literals = _dart_code_and_literals(body, mark_strings=True)
    for position, verb in literals:
        prefix = code[:position]
        call = re.search(r"(?:^=>|\breturn(?:\s+await)?|=\s*await)\s+([\w.]+)\s*\(\s*$", prefix)
        if not call or (dispatch and call[1] not in dispatch):
            continue
        depth = prefix.count("{") - prefix.count("}")
        if depth != int(body.startswith("{")) and not (
            depth == 2 and re.search(r"\btry\s*\{\s*$", prefix[:call.start()])
        ):
            continue
        _, end = _dart_string_end(body, position, False)
        comma = re.compile(r"\s*,\s*").match(body, end)
        if not comma:
            continue
        start = comma.end()
        if body[start:start+1] in ("'", '"'):
            _, finish = _dart_string_end(body, start, False)
        elif identifier := re.compile(r"\w+").match(body, start):
            finish = identifier.end()
        else:
            continue
        if not re.match(r"\s*[,)]", body[finish:]):
            continue
        expression = body[start:finish]
        # Only immutable, unambiguous method-local bindings are safe to
        # substitute. A shadowed class constant must not supply a route.
        if expression.isidentifier():
            assignments = list(re.finditer(rf"\b{re.escape(expression)}\s*=(?!=|>)", prefix))
            if assignments:
                if len(assignments) != 1:
                    continue
                local, = assignments
                if not re.search(r"\b(?:final|const)\s+(?:String\s+)?$", prefix[:local.start()]):
                    continue
                if prefix[:local.start()].count("{") - prefix[:local.start()].count("}") != 1:
                    continue
                expression = body[local.end():code.find(";", local.end())].strip()
        if any(re.search(rf"\b{key}\s*=(?!=|>)", prefix) for key in constants):
            continue
        path = _uri(expression, declaration, constants)
        if path:
            yield f"{verb} {path}"


def operation_checks(config, spec_name, endpoints, resource_filter):
    rules = settings(config, spec_name)
    resources = mapping(rules, "resources")
    overrides = mapping(rules, "operations")
    dispatch = mapping(rules, "dispatch")
    for resource, calls in dispatch.items():
        if resource not in resources or not names(calls, resource):
            raise ToolkitError(f"Expected dispatch targets for a mapped resource: {resource}")
    if not resources and not overrides:
        return {}, []
    if resource_filter == set():
        return {}, []
    paths = ClientPaths(config)
    errors = []
    results = {}
    if resource_filter is None:
        for stale in sorted((resources.keys() - set(endpoints.values())) | (overrides.keys() - endpoints.keys())):
            errors.append({"resource": stale, "reason": "Stale resource or operation evidence"})
    bodies = {}
    for operation, resource in sorted(endpoints.items()):
        if resource_filter is not None and resource not in resource_filter:
            continue
        if operation in overrides:
            targets = [overrides[operation]]
        elif resource in resources:
            targets = names(resources[resource], resource)
        else:
            continue
        matches = []
        for target in targets:
            if not isinstance(target, str):
                raise ToolkitError(f"Invalid operation target for {operation}")
            identity = (resource, target)
            if identity not in bodies:
                bodies[identity] = paths.resolve(target, routes=True, dispatch=dispatch.get(resource, []))
            if operation in bodies[identity]:
                matches.append(target)
        results[operation] = matches
        if len(matches) != 1:
            errors.append({"resource": operation, "reason": "Expected one public method with matching verb and path"})
    if resource_filter is None:
        used = {method for methods in results.values() for method in methods}
        candidates = {target for resource in resources for target in names(resources[resource], resource)}
        for target in sorted(candidates - used):
            errors.append({"resource": target, "reason": "Unused method in resource evidence"})
    return results, errors


def global_checks(config, spec, methods, direct):
    rules = mapping(settings(config, spec), "global_methods")
    paths = ClientPaths(config) if rules else None
    mapped, superseded, matched, missing = {}, {}, [], []
    for name in sorted(methods):
        if name not in rules:
            (matched if name in direct else missing).append(name)
            continue
        target = rules[name]
        if isinstance(target, dict):
            replacement = target.get("superseded_by")
            reason = target.get("reason")
            if not isinstance(reason, str) or not reason.strip() or not isinstance(replacement, str):
                raise ToolkitError(f"Invalid supersession for {name}")
            if replacement in methods and not isinstance(rules.get(replacement), dict):
                superseded[name] = target
            else:
                missing.append(name)
        elif paths.resolve(target):
            mapped[name] = target
        else:
            missing.append(name)
    for name, decision in list(superseded.items()):
        replacement = decision["superseded_by"]
        if replacement not in mapped and replacement not in matched:
            del superseded[name]
            missing.append(name)
    return {
        "mapped": mapped, "direct": matched, "superseded": superseded,
        "stale": sorted(rules.keys() - methods),
    }, sorted(missing)


def emits_tag(source, name, prop):
    """Only accept the first literal entry of an unconditional returned map."""
    values = prop.get("enum")
    expected = prop.get("const")
    if expected is None and "const" not in prop and isinstance(values, list) and len(values) == 1:
        expected = values[0]
    if (not isinstance(expected, str) or values not in (None, [expected])
            or prop.get("type", "string") != "string"):
        return False
    body = Declaration(source, name).method("toJson")
    code, literals = _dart_code_and_literals(body, mark_strings=True)
    match = re.match(r"=>\s*(?:<String,\s*dynamic>\s*)?\{\s*(@)\s*:\s*(@)\s*[,}]", code)
    if not match:
        return False
    end = _end(code, code.index("{"))
    if not end or code[end:].strip() != ";":
        return False
    # Every later entry must have a single known, non-overriding key.
    # Mask nested expressions before considering collection-level commas.
    # Dart elides an initial blank line in triple-quoted strings. Only
    # single-line literals prove the discriminator or a non-colliding key.
    tokens = {
        pos: value for pos, value in literals
        if not body.startswith(("'''", '"' * 3), pos + int(body[pos] == "r"))
    }
    if tokens.get(match.start(1)) != "type" or tokens.get(match.start(2)) != expected:
        return False
    start = match.end()
    depth = 0
    for pos in range(start, end):
        ch = code[pos]
        if not depth and ch in ",}":
            if not code[start:pos].strip():
                return ch == "}"
            condition = re.compile(r"\s*if\s*\(").match(code, start)
            if condition:
                start = _end(code, condition.end() - 1)
                if start is None:
                    return False
            key = re.compile(r"\s*(@)\s*:").match(code, start)
            if (not key or tokens.get(key.start(1)) in (None, "type")
                    or re.search(r"\belse\b|\.\.\.", code[start:pos])):
                return False
            start = pos + 1
        else:
            depth += (ch in "({[") - (ch in ")}]")
    return depth == 0


def codec_keys(declaration, direction):
    """Literal map entries and json['key'] lookups, never plain identifiers."""
    read = direction == "read"
    body = declaration.method("fromJson" if read else "toJson", factory=read)
    code, literals = _dart_code_and_literals(body, mark_strings=True)
    result = set()
    for pos, value in literals:
        prefix = code[:pos].rstrip()
        _, end = _dart_string_end(body, pos + int(body[pos] == "r"), body[pos] == "r")
        suffix = code[end:].lstrip()
        if read:
            if re.search(r"\bjson\s*\[$", prefix) and suffix.startswith("]"):
                result.add(value)
        elif suffix.startswith(":") and prefix.endswith(("{", ",", ")")):
            # A similarly named key inside a nested or discarded map is not
            # evidence that the serializer emits a top-level property.
            for opening in re.finditer(r"(?:^=>|\breturn)\s*(?:<[^;{}]+>\s*)?\{", prefix):
                before = prefix[:opening.start()]
                if before.count("{") - before.count("}") != int(body.startswith("{")):
                    continue
                end_map = _end(code, opening.end() - 1)
                tail = prefix[opening.end():]
                if end_map and pos < end_map and tail.count("{") == tail.count("}"):
                    result.add(value)
    return result


def field_checks(config, spec, entries, full, schema_names):
    coverage = config.manifest.coverage
    expected = mapping(coverage, "expected_properties")
    excluded = mapping(coverage, "excluded_properties")
    rules = mapping(settings(config, spec), "fields")
    selected = {entry.key: entry for entry in entries}
    issues = []
    checked, unsupported = {}, {}
    # A name alias for the primary declaration inherits its owner's
    # exclusions. An embedded class in that file has a separate inventory.
    aliases = {rule["owner"]: name for name, rule in rules.items()
               if isinstance(rule, dict) and isinstance(rule.get("owner"), str)
               and "symbol" not in rule and rule["owner"] != name}
    keys = set(expected) | set(excluded) | set(rules)
    keys.update(e.key for e in entries if e.excluded_properties)
    if "global" in excluded:
        keys.discard("global")
        if excluded["global"]:
            keys.update(selected)
    for name in sorted(keys):
        if name in aliases and name not in rules:
            continue
        rule = rules.get(name)
        if isinstance(rule, str):
            rule = {"direction": rule}
        if rule is not None and (not isinstance(rule, dict) or set(rule) - {
            "owner", "direction", "keys", "members", "wire", "symbol",
        }):
            raise ToolkitError(f"Invalid fields rule for {name}")
        options = rule or {}
        owner = options.get("owner", name)
        if not isinstance(owner, str):
            raise ToolkitError(f"Invalid owner for {name}")
        entry = selected.get(owner)
        if not entry and not full:
            continue
        if rule is None and not entry and owner in config.manifest.types and config.manifest.types[owner].spec != spec:
            continue
        requested = set(names(expected.get(name, []), name))
        requested.update(names(excluded.get(name, []), name))
        requested.update(names(excluded.get("global", []), "global"))
        if entry and options.get("symbol", entry.dart_class) == entry.dart_class:
            requested.update(entry.excluded_properties)
            if owner != name:
                requested.update(names(expected.get(owner, []), owner))
                requested.update(names(excluded.get(owner, []), owner))
        if rule is None:
            if requested:
                unsupported[name] = sorted(requested)
            continue
        requested.update(names(options.get("keys", []), name))
        direction = options.get("direction")
        if direction not in ("read", "write", "both") or not requested:
            raise ToolkitError(f"Expected directions and fields for {name}")
        wire = mapping(options, "wire")
        members = mapping(options, "members")
        if not all(isinstance(v, str) and v for v in [*wire.values(), *members.values()]):
            raise ToolkitError(f"Invalid field alias for {name}")
        if len({wire.get(k, k) for k in requested}) != len(requested):
            raise ToolkitError(f"Reused wire key for {name}")
        if (wire.keys() | members.keys()) - requested:
            raise ToolkitError(f"Stale field alias for {name}")
        if not entry or not entry.file:
            raise ToolkitError(f"Unresolved field owner {owner} for {name}")
        file = config.resolve_package_path(entry.file)
        symbol = options.get("symbol", entry.dart_class)
        if not isinstance(symbol, str) or not symbol:
            raise ToolkitError(f"Expected a symbol for {name}")
        declaration = Declaration(file.read_text() if file.is_file() else "", symbol)
        directions = ["read", "write"] if direction == "both" else [direction]
        codecs = {side: codec_keys(declaration, side) for side in directions}
        checked[name] = {"owner": owner, "symbol": symbol, "symbol_found": bool(declaration.code), "fields": {}}
        for key in sorted(requested):
            member = members.get(key, camel_case(key))
            literal = wire.get(key, key)
            found = any(declaration._members(rf"\bfinal\s+[\w<>,? .]+\s+{re.escape(member)}\s*[;=]"))
            evidence = {"field": found, **{side: literal in values for side, values in codecs.items()}}
            checked[name]["fields"][key] = {"member": member, "key": literal, **evidence}
            for check, ok in evidence.items():
                if not ok:
                    issues.append({"level": "error", "name": name, "file": entry.file,
                                   "message": f"{symbol}.{member} missing {check} evidence for '{literal}'"})
    return {
        "field_count": sum(len(item["fields"]) for item in checked.values()),
        "checked": checked, "unsupported_properties": unsupported,
        "unchecked_schema_less": sorted(e.key for e in entries if e.schema_name not in schema_names and e.key not in checked),
        "wire_tests_executed": False,
    }, issues


def alternative_digest(symbol, rule, entries, schemas):
    """Bind the reviewed associations independently of implementation formatting."""
    inventory = []
    for key in rule["schemas"]:
        entry = entries[key]
        inventory.append([asdict(entry), schemas[entry.schema_name]])
    data = [symbol, {k: v for k, v in rule.items() if k != "sha256"}, inventory]
    return sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()


def alternative_checks(config, spec, payload, entries, full):
    """Check acknowledged, intentionally shared replacements as a separate partition."""
    rules = mapping(settings(config, spec), "alternatives")
    active = {entry.key for entry in entries}
    skipped = {k: e for k, e in config.manifest.types.items() if e.spec == spec and e.kind == "skip"}
    schemas = payload.get("components", {}).get("schemas", {})
    claimed, passed, errors = set(), {}, []
    fixtures = set()
    for symbol, rule in rules.items():
        if not isinstance(rule, dict) or set(rule) - {
            "category", "file", "schemas", "read", "write", "fixture", "exception", "sha256",
        }:
            raise ToolkitError(f"Invalid evidence for {symbol}")
        keys = set(names(rule.get("schemas"), symbol))
        if not keys or claimed & keys:
            raise ToolkitError(f"Empty or reused schema evidence for {symbol}")
        claimed.update(keys)
        if not full and not active.intersection(keys):
            continue

        def fail(reason):
            errors.append({"level": "error", "name": symbol, "message": reason})

        if keys - skipped.keys() or any("acknowledged" not in skipped[k].tags or
                                        not (skipped[k].note or "").strip() for k in keys):
            fail("Expected acknowledged skip entries with compatibility notes")
            continue
        if not all(isinstance(rule.get(k), str) and rule[k].strip() for k in ("category", "file")):
            raise ToolkitError(f"Missing evidence category or file for {symbol}")
        if any(skipped[k].schema_name not in schemas for k in keys):
            fail("Missing schema for alternative evidence")
            continue
        before = len(errors)
        file = config.resolve_package_path(rule["file"])
        declaration = Declaration(file.read_text() if file.is_file() else "", symbol)
        digest = alternative_digest(symbol, rule, skipped, schemas)
        if rule.get("sha256") != digest:
            fail(f"Stale alternative association. Review before recording sha256 {digest}")
        for side in ("read", "write"):
            required = names(rule.get(side), side)
            missing = set(required) - codec_keys(declaration, side)
            if missing:
                fail(f"Missing {side} keys for alternative: {sorted(missing)}")
        if not (rule["read"] or rule["write"]):
            fail("Alternative needs at least one directional codec key")
        if "fixture" in rule:
            fixture = rule["fixture"]
            if not isinstance(fixture, dict) or set(fixture) != {"file", "anchor"} or "exception" in rule:
                raise ToolkitError(f"Invalid fixture for {symbol}")
            if not all(isinstance(v, str) and v.strip() for v in fixture.values()):
                raise ToolkitError(f"Invalid fixture for {symbol}")
            path = config.resolve_package_path(fixture["file"])
            if not path.is_relative_to(config.package_root / "test/unit") or not path.name.endswith("_test.dart"):
                raise ToolkitError(f"Expected unit fixture for {symbol}")
            identity = (path, fixture["anchor"])
            if identity in fixtures:
                raise ToolkitError(f"Reused fixture anchor for {symbol}")
            fixtures.add(identity)
            source = path.read_text() if path.is_file() else ""
            code, literals = _dart_code_and_literals(source)
            if not re.search(r"\bexpect(?:Later)?\s*\(", code) or not fixture["anchor"] or (
                    fixture["anchor"] not in {s for _, s in literals} and fixture["anchor"] not in code):
                fail("Missing alternative fixture or anchor")
        elif not isinstance(rule.get("exception"), str) or not rule["exception"].strip():
            fail("Alternative needs a unit fixture or justified exception")
        if before == len(errors):
            for key in sorted(keys & active):
                passed[key] = {"replacement": symbol, "rationale": skipped[key].note,
                               **{k: v for k, v in rule.items() if k not in ("schemas", "sha256")}}
    return {
        "alternatives": passed,
        "alternative_count": len(passed),
        "unverified_skip_count": len((active & skipped.keys()) - passed.keys()),
        "unverified_skips": {k: skipped[k].note for k in sorted((active & skipped.keys()) - passed.keys())},
        "direct_count": len(active - skipped.keys()),
    }, errors
