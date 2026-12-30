"""Opt-in structural checks for Live input union arms and scalar enums."""
from __future__ import annotations

import json
import re

from .dart_inspect import _dart_code_and_literals
from .evidence import Declaration, _end, mapping, names, settings


def _shape(node):
    """Drop annotations only at schema nodes. Preserve properties named 'title' etc."""
    if not isinstance(node, dict):
        raise ValueError("unsupported schema shape")
    result = {}
    for key, value in node.items():
        if key in {"description", "title", "default", "example", "examples", "x-oaiTypeLabel"}:
            continue
        if key == "properties":
            if not isinstance(value, dict):
                raise ValueError("expected properties map")
            value = {name: _shape(prop) for name, prop in value.items()}
        elif key in ("oneOf", "allOf", "anyOf"):
            value = [_shape(arm) for arm in value]
        elif key in ("items", "propertyNames", "additionalProperties") and isinstance(value, dict):
            value = _shape(value)
        if key == "const" and "enum" not in node:
            key, value = "enum", [value]
        result[key] = value
    return result


def _arm(schema, path):
    if not isinstance(path, str) or not re.fullmatch(
        r"(?:(?:properties/[\w-]+|items|(?:oneOf|anyOf)/\d+)/)*(?:oneOf|anyOf)/\d+", path
    ):
        raise ValueError("Expected relative oneOf or anyOf path")
    for step in path.split("/"):
        if isinstance(schema, list):
            schema = schema[int(step)]
        else:
            schema = schema[step]
    if not isinstance(schema, dict) or not schema:
        raise ValueError("Expected nonempty branch schema")
    return _shape(schema)


def _literal(body, symbol):
    # Only accept a direct validation call with a literal JSON-like Dart map.
    # Convert fixed tokens after removing comments, never evaluate source.
    code, strings = _dart_code_and_literals(body, mark_strings=True)
    match = re.fullmatch(
        r"=>\s*_validateInputSchema\(\s*(\{.*\})\s*,\s*rawValue\s*,\s*@\s*,?\s*\)\s*;",
        code, re.S,
    )
    if not match or not strings or strings[-1][1] != symbol:
        raise ValueError("Expected direct schema validation")
    tokens = re.sub(r",(?=\s*[}\]])", "", match[1])
    values = iter(value for _, value in strings[:-1])
    tokens = re.sub("@", lambda _: json.dumps(next(values)), tokens)
    return json.loads(tokens)


def _registry(text, code):
    start = re.search(r"\bconst Map<String, dynamic> _inputSchemas\s*=\s*\{", code)
    if not start or not (end := _end(code, start.end()-1)):
        raise ValueError("missing scalar registry")
    body = text[start.end():end-1]
    masked, strings = _dart_code_and_literals(body, mark_strings=True)
    literal = dict(strings)
    result = {}
    depth = 0
    key_pattern = re.compile(r"@\s*:\s*\{")
    for i, char in enumerate(masked):
        if not depth and i in literal:
            match = key_pattern.match(masked, i)
            if match and (not masked[:i].strip() or masked[:i].rstrip().endswith(",")):
                key = literal[i]
                if key in result:
                    raise ValueError(f"duplicate registry entry {key}")
                result[key] = body[match.end()-1:_end(masked, match.end()-1)]
        depth += (char == "{") - (char == "}")
    return result


def _scalar(child, schema, shape, registry):
    if (set(shape) != {"enum", "type"} or shape["type"] != "string"
            or not shape["enum"] or not all(isinstance(s, str) for s in shape["enum"])):
        return "expected named string enum"
    code, strings = _dart_code_and_literals(child.method("validate"), mark_strings=True)
    if (not re.fullmatch(r"=>\s*_validateInputComponent\(\s*@\s*,\s*rawValue\s*,\s*@\s*,?\s*\);", code)
            or [value for _, value in strings] != [schema, child.name]):
        return "missing named schema validation"
    code, strings = _dart_code_and_literals(registry[schema], mark_strings=True)
    if (not re.fullmatch(r"\{\s*@\s*:\s*\[\s*@(?:\s*,\s*@)*\s*,?\s*\]\s*,\s*@\s*:\s*@\s*,?\s*\}", code)
            or [value for _, value in strings] != ["enum", *shape["enum"], "type", "string"]):
        return "scalar registry differs from spec"
    if not list(child._members(r"\bString get value\s*=>\s*rawValue! as String;")):
        return "missing string accessor"
    return None


def _check(child, parent, shape):
    symbol = re.escape(child.name)
    if parent and not re.search(rf"\breturn\s+{symbol}\.fromJson\(\s*wireValue\s*,?\s*\)",
                     _dart_code_and_literals(parent.method("fromJson", factory=True))[0]):
        return "missing parent factory dispatch"
    if not list(child._members(
        rf"\b{symbol}\.fromJson\(\s*Object\? value,?\s*\)\s*:\s*rawValue\s*=\s*"
        r"_snapshotInputValue\(\s*value\s*,\s*,?\s*\)\s*\{\s*validate\(\);\s*\}"
    )):
        return "missing validated snapshot constructor"
    if not list(child._members(r"\bfinal\s+Object\?\s+rawValue\s*;")):
        return "missing final snapshot field"
    if not list(child._members(
        rf"\b{symbol}\s+copyWith\(\s*\{{\s*Object\? value\s*=\s*liveUnset\s*,?\s*\}}\s*\)"
    )):
        return "missing copy sentinel"
    if not list(child._members(r"\bget\s+value\s*=>[^;]*\brawValue\b")):
        return "missing value getter"
    if not re.fullmatch(r"=>\s*rawValue\s*;", child.method("toJson")):
        return "missing scalar serializer"
    copy, _ = _dart_code_and_literals(child.method("copyWith"))
    if not re.match(rf"=>\s*{symbol}\.fromJson\(\s*identical\(value, liveUnset\)\s*"
                    r"\?\s*rawValue\s*:\s*_inputWire\(\s*value\s*,", copy):
        return "missing revalidating copy"
    if not parent:
        return None
    literal = _literal(child.method("validate"), child.name)
    if json.dumps(literal, sort_keys=True) != json.dumps(shape, sort_keys=True):
        return "validator shape differs from spec"
    return None


def verify(config, spec, payload, selected, full):
    options = settings(config, spec)
    rules = mapping(options, "value_branches")
    scalars = names(options.get("scalar_enums", []), "scalar_enums")
    entries = {entry.key: entry for entry in selected}
    sources, registries, checked, issues = {}, {}, {}, []
    claims = set()
    for key in [*rules, *scalars]:
        if not full and key not in entries:
            continue
        entry = entries.get(key)
        try:
            if not entry or key in rules and key in scalars:
                raise ValueError("expected one selected value binding")
            if entry.file not in sources:
                source = config.resolve_package_path(entry.file).read_text()
                sources[entry.file] = source, _dart_code_and_literals(source)[0]
            text, code = sources[entry.file]
            child = Declaration(text, entry.dart_class, code=code)
            pointer = f"#/components/schemas/{entry.schema_name}"
            schema = payload["components"]["schemas"][entry.schema_name]
            if key in rules:
                parent = config.manifest.types[entry.parent]
                if (entry.kind != "sealed_variant" or parent.kind != "sealed_parent"
                        or parent.spec != spec or parent.file != entry.file
                        or parent.schema_name != entry.schema_name):
                    raise ValueError("expected same-file union parent")
                if not re.search(
                    rf"\bclass\s+{re.escape(entry.dart_class)}\s+extends\s+{re.escape(parent.dart_class)}\s*\{{",
                    code,
                ):
                    raise ValueError("wrong Dart union parent")
                shape = _arm(schema, rules[key])
                pointer += "/" + rules[key]
                if pointer in claims:
                    raise ValueError("reused branch")
                claims.add(pointer)
                if "$ref" in shape and shape["$ref"].split("/")[-1] not in payload["components"]["schemas"]:
                    raise ValueError("missing branch reference")
                problem = _check(child, Declaration(text, parent.dart_class, code=code), shape)
            else:
                if entry.kind not in {"enum", "object"}:
                    raise ValueError("expected scalar adapter")
                if entry.file not in registries:
                    registries[entry.file] = _registry(text, code)
                problem = _check(child, None, None) or _scalar(
                    child, entry.schema_name, _shape(schema), registries[entry.file],
                )
            if problem:
                raise ValueError(problem)
            checked[key] = pointer
        except (OSError, KeyError, TypeError, IndexError, ValueError, StopIteration) as error:
            issues.append({"name": key, "level": "error", "file": entry.file if entry else None,
                           "message": f"Invalid value codec: {error}"})
    return checked, issues
