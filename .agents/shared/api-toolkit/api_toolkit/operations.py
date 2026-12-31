from __future__ import annotations

import ast
import functools
import inspect
import json
import os
import re
import shutil
import subprocess
import tarfile
import tempfile
import time
from collections import defaultdict
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from html.parser import HTMLParser
from pathlib import Path
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.parse import unquote
from urllib.request import Request, urlopen

from . import config as toolkit_config
from . import audit_reviews, branches, contracts, evidence, reviews
from .tokens import count_tokens, format_token_count
from .config import (
    AuthConfig,
    EXIT_FAILURE,
    EXIT_SUCCESS,
    EXIT_USAGE,
    DocumentationConfig,
    ManifestEntry,
    ReferenceImplConfig,
    ReferenceSymbolConfig,
    SpecConfig,
    ToolkitConfig,
    ToolkitError,
    default_output_dir,
    dump_manifest,
    extract_hash_from_url,
    fetch_remote_document,
    get_api_key,
    load_toolkit_config,
    read_json_file,
    read_structured_file,
    read_structured_text,
    repo_root_from_path,
    stderr,
    validate_identifier,
    validate_output_path,
    write_json,
)
from .dart_inspect import (
    _dart_code_and_literals,
    DartField,
    camel_case,
    dart_enum_constant_names,
    contains_all_names,
    extract_class_block,
    extract_dart_declaration,
    extract_fields,
    extract_from_json_keys,
    extract_method_body,
    extract_named_factories,
    extract_public_methods,
    find_declared_classes,
    read_text,
    snake_case,
    to_pascal_case,
)


HTTP_METHODS = ("get", "post", "put", "patch", "delete", "head", "options", "trace")
# Built-in OpenAPI/JSON Schema type names. Any bare string NOT in this set is
# treated as a schema reference (e.g. "Tool", "Content") rather than a primitive.
_OPENAPI_BUILTIN_TYPES = frozenset({"string", "integer", "number", "boolean", "array", "object", "null"})
UNKNOWN_ENUM_FALLBACKS = {"unknown", "unspecified"}
# Dart keywords that cannot be identifiers, plus the names reserved by Enum.
_DART_RESERVED_ENUM_MEMBERS = frozenset({
    "assert", "break", "case", "catch", "class", "const", "continue", "default",
    "do", "else", "enum", "extends", "false", "final", "finally", "for", "if",
    "in", "is", "new", "null", "rethrow", "return", "super", "switch", "this",
    "throw", "true", "try", "var", "void", "while", "with",
    "hashCode", "index", "noSuchMethod", "runtimeType", "toString", "values",
})
MAX_VERSION_HISTORY = 10
VERSION_SEGMENT_RE = re.compile(r"^v\d+")
PART_OF_RE = re.compile(r"\bpart of\b")
WORKSPACE_BLOCK_RE = re.compile(r"workspace:\n((?:\s+- .+\n)+)")
DART_EXPORT_DIRECTIVE_RE = re.compile(r"\bexport\b[\s\S]*?;")
DART_QUOTED_PATH_RE = re.compile(r"""(['"])([^'"]+\.dart)\1""")
DART_RESOURCE_GETTER_RE = re.compile(r"\b([A-Z]\w*Resource)\??\s+get\s+(\w+)\s*(?:=>|{)")
README_HEADING_RE = re.compile(r"^(#{1,3})\s+(.+?)\s*$")
README_FENCE_RE = re.compile(r"^```")
README_EXAMPLE_LINK_RE = re.compile(r"\[[^\]]+\]\(((?:\./|https://[^\s)]+/)?example/[^)\n]+\.dart)\)")
README_CODE_BLOCK_RE = re.compile(r"```([^\n`]*)\n([\s\S]*?)\n```")
README_EMOJI_RE = re.compile(r"[\U0001F300-\U0001FAFF]")
README_LLMS_LINK_RE = re.compile(r"\[llms\.txt\]\(\./llms\.txt\)", re.IGNORECASE)
MARKDOWN_LINK_RE = re.compile(r"!\[[^\]]*\]\([^)]+\)|\[(?P<label>[^\]]+)\]\([^)]+\)")
MARKDOWN_DECORATION_RE = re.compile(r"[*`]+")
MARKDOWN_ATX_HEADING_RE = re.compile(r"^(#{1,6})(\s+.*)$")
HTML_TAG_RE = re.compile(r"<[^>]+>")
PUBSPEC_FIELD_RE = re.compile(r"^(?P<indent>\s*)(?P<key>[A-Za-z_][\w-]*):(?:\s*(?P<value>.+?)\s*)?$")
PACKAGE_LLMS_CALLOUT = (
    "> [!TIP]\n"
    "> Coding agents: start with [llms.txt](./llms.txt). "
    "It links to the package docs, examples, and optional references in a compact format.\n"
)
SPONSOR_PARAGRAPH = (
    "If these packages are useful to you or your company, please consider "
    "[sponsoring the project](https://github.com/sponsors/davidmigloz). "
    "Development and maintenance are provided to the community for free, "
    "but integration tests against real APIs and the tooling required to "
    "build and verify releases still have real costs. Your support, at any "
    "level, helps keep these packages maintained and free for the Dart & "
    "Flutter community."
)
SPONSOR_WIDGET = (
    "<p align=\"center\">\n"
    "  <a href=\"https://github.com/sponsors/davidmigloz\">\n"
    "    <img src='https://raw.githubusercontent.com/davidmigloz/sponsors/main/sponsors.svg'/>\n"
    "  </a>\n"
    "</p>"
)


@dataclass(frozen=True, slots=True)
class OpenApiDocResource:
    resource_key: str
    access_path: str
    example_key: str


def _load_spec_payload(path: Path) -> dict[str, Any]:
    payload = read_structured_file(path)
    if not isinstance(payload, dict):
        raise ToolkitError(f"Spec payload at {path} must be an object")
    return payload


def _selected_spec_path(config: ToolkitConfig, spec_name: str, *, prefer_fetched: bool = False) -> Path:
    fetched = config.fetched_spec_path(spec_name)
    canonical = config.canonical_spec_path(spec_name)
    if prefer_fetched and fetched.exists():
        return fetched
    if canonical.exists():
        return canonical
    if fetched.exists():
        return fetched
    raise ToolkitError(f"No spec found for '{spec_name}'. Run fetch first or check {canonical}")


def _infer_openapi_kind(schema_name: str, schema: dict[str, Any]) -> str:
    if schema.get("enum"):
        return "enum"
    if schema.get("oneOf") and all("$ref" in item for item in schema.get("oneOf", [])):
        return "sealed_parent"
    return "object"


def _resource_patterns_from_spec(spec: dict[str, Any]) -> dict[str, Any]:
    categories: dict[str, Any] = {}
    for path in sorted(spec.get("paths", {})):
        parts = _trim_path_prefixes(path.strip("/").split("/"))
        if not parts:
            continue
        resource = parts[0].replace("-", "_")
        categories.setdefault(
            resource,
            {
                "patterns": sorted({resource, resource.rstrip("s"), resource.replace("_", "")}),
                "directory": resource,
            },
        )
    return categories


def _infer_category(schema_name: str, placement: dict[str, Any]) -> str:
    name_lower = schema_name.lower()
    categories = placement.get("categories", {})
    for category, details in categories.items():
        for pattern in details.get("patterns", []):
            if pattern and pattern.lower() in name_lower:
                return details.get("directory", category)
    return placement.get("default_category", "common")


def _is_path_parameter(segment: str) -> bool:
    return segment.startswith("{") and segment.endswith("}")


def _trim_path_prefixes(parts: list[str]) -> list[str]:
    trimmed = list(parts)
    while trimmed and (_is_path_parameter(trimmed[0]) or trimmed[0] == "api" or VERSION_SEGMENT_RE.match(trimmed[0])):
        trimmed = trimmed[1:]
    return trimmed


def _resolve_ref(ref: str) -> str:
    """Extract the last segment from a JSON Reference string (e.g. ``#/components/schemas/Foo`` → ``Foo``).

    Raises ``ValueError`` if *ref* is empty or the resolved segment is empty.
    """
    if not ref:
        raise ValueError("Empty $ref string")
    segment = ref.split("/")[-1]
    if not segment:
        raise ValueError(f"$ref resolved to an empty segment: {ref!r}")
    return segment


def _match_excluded_path(pattern: str, path: str) -> bool:
    """Return whether *path* matches *pattern* via :func:`re.match`.

    Raises ``ToolkitError`` if *pattern* is not a valid regular expression.
    """
    try:
        return re.match(pattern, path) is not None
    except re.error as exc:
        raise ToolkitError(f"Invalid excluded_paths regex pattern {pattern!r}: {exc}") from exc


def _normalize_resource_name(name: str) -> str:
    """Return *name* in camelCase with ``_resource`` removed.

    Used when generating documentation resource accessor paths.
    """
    return camel_case(name.replace("_resource", "").replace("-", "_"))


def _normalize_coverage_resource_name(name: str) -> str:
    """Return *name* in snake_case with ``_resource`` removed.

    Query/fragment parts are removed first.  Used for coverage-report resource keys.
    """
    base = re.split(r"[?#]", name, maxsplit=1)[0]
    return snake_case(base.replace("_resource", "").replace("-", "_")).replace("__", "_")


def _normalize_example_name(name: str) -> str:
    """Return *name* in snake_case with the ``_example`` suffix stripped.

    Used for example-file lookup keys.
    """
    return snake_case(name).removesuffix("_example")


def _discover_openapi_doc_resources(config: ToolkitConfig) -> list[OpenApiDocResource]:
    resources_dir = config.package_root / config.package.resources_dir
    if not resources_dir.exists():
        return []

    discovered: list[OpenApiDocResource] = []
    for path in sorted(resources_dir.rglob("*_resource.dart")):
        rel_path = path.relative_to(resources_dir)
        if path.name.startswith(".") or any(part.startswith(".") for part in rel_path.parts):
            continue

        stem = path.stem.replace("_resource", "")
        resource_key = _normalize_resource_name(path.stem)
        directories = list(rel_path.parts[:-1])

        if not directories:
            access_path = resource_key
            example_key = _normalize_example_name(stem)
        else:
            parent_segments = [_normalize_resource_name(part) for part in directories]
            example_key = _normalize_example_name(directories[0])
            parent_dir = directories[-1]
            if stem == parent_dir:
                access_segments = parent_segments
            elif stem.startswith(f"{parent_dir}_"):
                access_segments = [*parent_segments, _normalize_resource_name(stem[len(parent_dir) + 1 :])]
            else:
                access_segments = [*parent_segments, _normalize_resource_name(stem)]
            access_path = ".".join(access_segments)

        discovered.append(
            OpenApiDocResource(
                resource_key=resource_key,
                access_path=access_path,
                example_key=example_key,
            )
        )

    return discovered


def _infer_file_for_schema(models_dir: str, placement: dict[str, Any], schema_name: str) -> str:
    directory = _infer_category(schema_name, placement)
    return f"{models_dir}/{directory}/{snake_case(schema_name)}.dart"


def _normalize_discriminator_mapping(mapping: dict[str, Any]) -> dict[str, str]:
    normalized: dict[str, str] = {}
    for discriminator_value, target in mapping.items():
        if not isinstance(target, str):
            continue
        normalized[_resolve_ref(target)] = discriminator_value
    return normalized


def _build_initial_manifest_from_spec(
    *,
    spec: dict[str, Any],
    package_name: str,
    spec_name: str,
    models_dir: str,
    existing_placement: dict[str, Any] | None = None,
) -> dict[str, Any]:
    placement = existing_placement or {
        "categories": _resource_patterns_from_spec(spec),
        "default_category": "common",
        "parent_model_patterns": {},
    }
    manifest: dict[str, Any] = {
        "surface": "openapi",
        "type_mappings": {},
        "placement": placement,
        "coverage": {
            "excluded_paths": [],
            "excluded_tags": [],
            "priority_resources": [],
            "notes": {},
            "expected_properties": {},
            "excluded_properties": {"global": []},
        },
        "types": {},
    }
    schemas = spec.get("components", {}).get("schemas", {})
    for schema_name, schema in sorted(schemas.items()):
        kind = _infer_openapi_kind(schema_name, schema)
        manifest["types"][schema_name] = {
            "spec": spec_name,
            "kind": kind,
            "dart_class": to_pascal_case(schema_name),
            "file": _infer_file_for_schema(models_dir, placement, schema_name),
            "schema": schema_name,
        }
        if kind == "sealed_parent":
            discriminator = schema.get("discriminator", {})
            if discriminator:
                manifest["types"][schema_name]["discriminator"] = {
                    "field": discriminator.get("propertyName"),
                    "mapping": _normalize_discriminator_mapping(discriminator.get("mapping", {})),
                }
    return manifest


def _read_git_file(repo_root: Path, git_ref: str, path: Path) -> dict[str, Any]:
    relative = path.resolve().relative_to(repo_root.resolve())
    completed = subprocess.run(
        ["git", "show", f"{git_ref}:{relative.as_posix()}"],
        cwd=repo_root,
        capture_output=True,
        text=True,
        check=False,
    )
    if completed.returncode != 0:
        raise ToolkitError(f"Unable to read {relative} from git ref '{git_ref}': {completed.stderr.strip()}")
    payload = read_structured_text(completed.stdout, source=f"{relative} from git ref '{git_ref}'")
    if not isinstance(payload, dict):
        raise ToolkitError(f"Payload at {relative} from git ref '{git_ref}' must be an object")
    return payload


def _load_old_new_payloads(
    config: ToolkitConfig,
    spec_name: str,
    *,
    baseline: Path | None = None,
    git_ref: str | None = None,
) -> tuple[dict[str, Any], dict[str, Any]]:
    canonical_path = config.canonical_spec_path(spec_name)
    if git_ref:
        old_payload = _read_git_file(config.repo_root, git_ref, canonical_path)
    else:
        old_payload = _load_spec_payload(baseline or canonical_path)
    new_payload = _load_spec_payload(_selected_spec_path(config, spec_name, prefer_fetched=True))
    return old_payload, new_payload


def _extract_openapi_endpoints(spec: dict[str, Any]) -> dict[str, dict[str, Any]]:
    endpoints: dict[str, dict[str, Any]] = {}
    for path, path_payload in spec.get("paths", {}).items():
        for method in HTTP_METHODS:
            if method not in path_payload:
                continue
            operation = path_payload[method]
            key = f"{method.upper()} {path}"
            tags = operation.get("tags", [])
            endpoints[key] = {
                "path": path,
                "method": method.upper(),
                "operation_id": operation.get("operationId", ""),
                "summary": operation.get("summary", ""),
                "tags": tags,
                "request_schema": _extract_operation_schema(operation.get("requestBody")),
                "response_schema": _extract_response_schema(operation.get("responses", {})),
                "parameters": sorted(parameter.get("name", "") for parameter in operation.get("parameters", [])),
            }
    return endpoints


def _extract_operation_schema(request_body: Any) -> str | None:
    if not isinstance(request_body, dict):
        return None
    content = request_body.get("content", {})
    schema = content.get("application/json", {}).get("schema", {})
    if "$ref" in schema:
        return _resolve_ref(schema["$ref"])
    return None


def _extract_response_schema(responses: dict[str, Any]) -> str | None:
    for status, response in responses.items():
        if not status.startswith("2") and status != "default":
            continue
        content = response.get("content", {})
        schema = content.get("application/json", {}).get("schema", {})
        if "$ref" in schema:
            return _resolve_ref(schema["$ref"])
    return None


def _empty_flattened_schema() -> dict[str, Any]:
    return {
        "type": "object",
        "properties": {},
        "required": set(),
        "enum_values": {},
        "union_members": set(),
        "description": "",
    }


def _openapi_enum_value_key(value: Any) -> tuple[str, Any]:
    # Python bools and numbers can compare equal. Keep the JSON types distinct
    # and use the same typed key both for sorting and for comparing spec pins.
    comparable = value if isinstance(value, (str, int, float)) else json.dumps(value, sort_keys=True)
    return type(value).__name__, comparable


def _flatten_schema(schema: dict[str, Any], all_schemas: dict[str, Any], resolving_refs: tuple[str, ...] = ()) -> dict[str, Any]:
    result = {
        "type": schema.get("type", "object"),
        "properties": {},
        "required": set(schema.get("required", [])),
        "enum_values": {_openapi_enum_value_key(value): value for value in schema.get("enum", [])},
        "union_members": set(),
        "description": schema.get("description", ""),
    }

    if "$ref" in schema:
        ref_name = _resolve_ref(schema["$ref"])
        if ref_name in resolving_refs:
            return _empty_flattened_schema()
        ref_schema = all_schemas.get(ref_name, {})
        return _flatten_schema(ref_schema, all_schemas, (*resolving_refs, ref_name))

    for item in schema.get("allOf", []):
        flattened = _flatten_schema(item, all_schemas, resolving_refs)
        result["properties"].update(flattened["properties"])
        result["required"].update(flattened["required"])
        result["enum_values"].update(flattened["enum_values"])
        result["union_members"].update(flattened["union_members"])

    result["properties"].update(schema.get("properties", {}))

    for union_key in ("oneOf", "anyOf"):
        for item in schema.get(union_key, []):
            if "$ref" in item:
                result["union_members"].add(_resolve_ref(item["$ref"]))
            elif "type" in item:
                result["union_members"].add(f"{union_key}:{item['type']}")

    return result


def _extract_openapi_schemas(spec: dict[str, Any]) -> dict[str, dict[str, Any]]:
    schemas = spec.get("components", {}).get("schemas", {})
    results: dict[str, dict[str, Any]] = {}
    for name, schema in schemas.items():
        flattened = _flatten_schema(schema, schemas)
        results[name] = {
            "name": name,
            "type": flattened["type"],
            "properties": flattened["properties"],
            "required": sorted(flattened["required"]),
            "enum_values": [value for _, value in sorted(flattened["enum_values"].items())],
            "union_members": sorted(flattened["union_members"]),
        }
    return results


def _schema_constraints(schema: dict[str, Any]) -> str:
    # Keep the existing order-independent comparison for set-like keywords.
    # Preserve JSON types (in particular, true and 1 compare equal in Python).
    result = {}
    for key, value in schema.items():
        if key in {"description", "title", "examples", "example"}:
            continue
        if key in {"enum", "required", "type"} and isinstance(value, list):
            value = sorted(value, key=_openapi_enum_value_key)
        result[key] = value
    return json.dumps(result, sort_keys=True)


def _compare_openapi(old_spec: dict[str, Any], new_spec: dict[str, Any]) -> dict[str, Any]:
    old_endpoints = _extract_openapi_endpoints(old_spec)
    new_endpoints = _extract_openapi_endpoints(new_spec)
    old_schemas = _extract_openapi_schemas(old_spec)
    new_schemas = _extract_openapi_schemas(new_spec)

    endpoint_keys_old = set(old_endpoints)
    endpoint_keys_new = set(new_endpoints)
    schema_keys_old = set(old_schemas)
    schema_keys_new = set(new_schemas)

    modified_endpoints: list[dict[str, Any]] = []
    for key in sorted(endpoint_keys_old & endpoint_keys_new):
        old_ep = old_endpoints[key]
        new_ep = new_endpoints[key]
        changes = []
        if old_ep["request_schema"] != new_ep["request_schema"]:
            changes.append({"type": "request_schema_changed", "old": old_ep["request_schema"], "new": new_ep["request_schema"]})
        if old_ep["response_schema"] != new_ep["response_schema"]:
            changes.append({"type": "response_schema_changed", "old": old_ep["response_schema"], "new": new_ep["response_schema"]})
        old_params = set(old_ep["parameters"])
        new_params = set(new_ep["parameters"])
        for item in sorted(new_params - old_params):
            changes.append({"type": "parameter_added", "name": item})
        for item in sorted(old_params - new_params):
            changes.append({"type": "parameter_removed", "name": item, "breaking": True})
        if changes:
            modified_endpoints.append({"endpoint": new_ep, "changes": changes})

    modified_schemas: list[dict[str, Any]] = []
    for key in sorted(schema_keys_old & schema_keys_new):
        old_schema = old_schemas[key]
        new_schema = new_schemas[key]
        changes = []
        old_props = set(old_schema["properties"])
        new_props = set(new_schema["properties"])
        for prop in sorted(new_props - old_props):
            changes.append({"type": "property_added", "property": prop, "breaking": prop in new_schema["required"]})
        for prop in sorted(old_props - new_props):
            changes.append({"type": "property_removed", "property": prop, "breaking": True})
        old_values = old_schema["enum_values"]
        new_values = new_schema["enum_values"]
        if list(map(_openapi_enum_value_key, old_values)) != list(map(_openapi_enum_value_key, new_values)):
            changes.append({
                "type": "enum_changed",
                "old": old_values,
                "new": new_values,
            })
        if old_schema["union_members"] != new_schema["union_members"]:
            changes.append({
                "type": "union_members_changed",
                "old": old_schema["union_members"],
                "new": new_schema["union_members"],
            })
        # A property inventory misses changes inside an existing property
        # or nullable branch, and constants need not have an enum array.
        # Keep such schemas in the changed selection even if the normalized
        # summary cannot describe the difference. Be conservative about
        # nested annotations. Ignore only top-level descriptive metadata.
        if not changes:
            old_raw = old_spec["components"]["schemas"][key]
            new_raw = new_spec["components"]["schemas"][key]
            if old_schema["required"] != new_schema["required"]:
                changes.append({"type": "required_changed", "old": old_schema["required"], "new": new_schema["required"]})
            elif _schema_constraints(old_raw) != _schema_constraints(new_raw):
                changes.append({"type": "schema_constraints_changed"})
        if changes:
            modified_schemas.append({"schema": new_schema, "changes": changes})

    return {
        "endpoints": {
            "added": [new_endpoints[key] for key in sorted(endpoint_keys_new - endpoint_keys_old)],
            "modified": modified_endpoints,
            "removed": [old_endpoints[key] for key in sorted(endpoint_keys_old - endpoint_keys_new)],
        },
        "schemas": {
            "added": [new_schemas[key] for key in sorted(schema_keys_new - schema_keys_old)],
            "modified": modified_schemas,
            "removed": [old_schemas[key] for key in sorted(schema_keys_old - schema_keys_new)],
        },
    }


def _extract_ws_types(schema: dict[str, Any]) -> dict[str, dict[str, Any]]:
    message_types = schema.get("message_types", {})
    config_types = schema.get("config_types", {})
    enums = schema.get("enums", {})
    return {
        "client_messages": message_types.get("client", {}),
        "server_messages": message_types.get("server", {}),
        "config_types": config_types,
        "enums": enums,
    }


def _compare_named_maps(old_map: dict[str, Any], new_map: dict[str, Any], *, field_key: str = "fields") -> dict[str, Any]:
    old_keys = set(old_map)
    new_keys = set(new_map)
    modified = []
    for key in sorted(old_keys & new_keys):
        old_item = old_map[key]
        new_item = new_map[key]
        changes = []
        if field_key == "fields":
            old_fields = set(old_item.get("fields", {}))
            new_fields = set(new_item.get("fields", {}))
            if old_fields != new_fields:
                changes.append(
                    {
                        "added_fields": sorted(new_fields - old_fields),
                        "removed_fields": sorted(old_fields - new_fields),
                    }
                )
        elif field_key == "values":
            old_values = set(old_item.get("values", []))
            new_values = set(new_item.get("values", []))
            if old_values != new_values:
                changes.append(
                    {
                        "added_values": sorted(new_values - old_values),
                        "removed_values": sorted(old_values - new_values),
                    }
                )
        if changes:
            modified.append({"name": key, "changes": changes})

    return {
        "added": sorted(new_keys - old_keys),
        "removed": sorted(old_keys - new_keys),
        "modified": modified,
    }


def _compare_websocket(old_spec: dict[str, Any], new_spec: dict[str, Any]) -> dict[str, Any]:
    old_types = _extract_ws_types(old_spec)
    new_types = _extract_ws_types(new_spec)
    return {
        "client_messages": _compare_named_maps(old_types["client_messages"], new_types["client_messages"], field_key="fields"),
        "server_messages": _compare_named_maps(old_types["server_messages"], new_types["server_messages"], field_key="fields"),
        "config_types": _compare_named_maps(old_types["config_types"], new_types["config_types"], field_key="fields"),
        "enums": _compare_named_maps(old_types["enums"], new_types["enums"], field_key="values"),
    }


def _coverage_gaps(config, spec, spec_name, *, resource_filter=None):
    resources_dir = config.package_root / config.package.resources_dir

    excluded_paths = config.manifest.coverage.get("excluded_paths", [])
    excluded_tags = set(config.manifest.coverage.get("excluded_tags", []))
    excluded_resources = {
        _normalize_coverage_resource_name(item)
        for item in config.manifest.coverage.get("excluded_resources", [])
    }
    resource_aliases = {
        _normalize_coverage_resource_name(resource): _normalize_coverage_resource_name(alias)
        for resource, alias in config.manifest.coverage.get("resource_aliases", {}).items()
    }
    expected_resources: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for path, path_payload in spec.get("paths", {}).items():
        if any(_match_excluded_path(pattern, path) for pattern in excluded_paths):
            continue
        for method in HTTP_METHODS:
            if method not in path_payload:
                continue
            operation = path_payload[method]
            if excluded_tags and any(tag in excluded_tags for tag in operation.get("tags", [])):
                continue
            resource = _resource_name_for_path(path)
            if resource_filter is not None and resource not in resource_filter:
                continue
            if resource in excluded_resources:
                continue
            expected_resources[resource].append({"method": method.upper(), "path": path})

    implemented = {_normalize_coverage_resource_name(path.stem) for path in resources_dir.glob("**/*_resource.dart")}
    operations = {
        f"{item['method']} {item['path']}": resource
        for resource, endpoints in expected_resources.items()
        for item in endpoints
    }
    mapped, gaps = evidence.operation_checks(config, spec_name, operations, resource_filter)
    if not resources_dir.exists() and (operations.keys() - mapped.keys()):
        gaps.append({"resource": "*", "reason": f"Missing resources directory: {config.package.resources_dir}"})
    for resource, endpoints in sorted(expected_resources.items()):
        endpoints = [item for item in endpoints if f"{item['method']} {item['path']}" not in mapped]
        if not endpoints:
            continue
        implemented_name = resource_aliases.get(resource, resource)
        alternatives = {implemented_name, implemented_name.rstrip("s"), f"{implemented_name}s"}
        if not alternatives & implemented:
            gaps.append({"resource": resource, "reason": "No matching resource file", "endpoints": endpoints})
    return gaps, {
        "method_routes": mapped,
        "filename_only": sorted(operations.keys() - mapped.keys()),
    }


def _resource_name_for_path(path: str) -> str:
    parts = _trim_path_prefixes(path.strip("/").split("/"))
    return _normalize_coverage_resource_name(parts[0]) if parts else "root"


def _endpoint_action_issues(
    config: ToolkitConfig,
    spec: dict[str, Any],
    *,
    resource_filter: set[str] | None = None,
) -> list[dict[str, Any]]:
    """Verify that spec action suffixes appear in corresponding resource files.

    For each OpenAPI path with an action suffix (e.g. ``:generateContent``),
    checks that the action string appears in at least one resource file for the
    matching resource.  Missing resource files are ignored — they are already
    caught by :func:`_coverage_gaps`.
    """
    resources_dir = config.package_root / config.package.resources_dir
    if not resources_dir.exists():
        return []

    excluded_paths = config.manifest.coverage.get("excluded_paths", [])
    excluded_tags = set(config.manifest.coverage.get("excluded_tags", []))
    excluded_resources = {
        _normalize_coverage_resource_name(item)
        for item in config.manifest.coverage.get("excluded_resources", [])
    }
    resource_aliases = {
        _normalize_coverage_resource_name(resource): _normalize_coverage_resource_name(alias)
        for resource, alias in config.manifest.coverage.get("resource_aliases", {}).items()
    }

    # Build map: normalized resource name -> list of resource file paths
    resource_files: dict[str, list[Path]] = defaultdict(list)
    for path in resources_dir.glob("**/*_resource*.dart"):
        stem = path.stem
        # Strip platform suffixes and _resource to get the base name
        base = re.sub(r"_resource(_io|_web|_stub)?$", "", stem)
        resource_files[_normalize_coverage_resource_name(base)].append(path)

    issues: list[dict[str, Any]] = []
    # Cache file contents to avoid re-reading the same file for multiple actions
    file_contents: dict[Path, str] = {}

    for spec_path, path_payload in spec.get("paths", {}).items():
        if any(_match_excluded_path(pattern, spec_path) for pattern in excluded_paths):
            continue

        # Extract action suffix from the last path segment
        segments = spec_path.strip("/").split("/")
        last_segment = segments[-1] if segments else ""
        if ":" not in last_segment:
            continue
        action = last_segment.split(":")[-1]

        # Collect operations (skip path-level params-only entries with no methods)
        operations = [path_payload[method] for method in HTTP_METHODS if method in path_payload]
        if not operations:
            continue
        if excluded_tags:
            has_included_operation = any(
                not any(tag in excluded_tags for tag in operation.get("tags", []))
                for operation in operations
            )
            if not has_included_operation:
                continue

        resource = _resource_name_for_path(spec_path)
        if resource_filter is not None and resource not in resource_filter:
            continue
        if resource in excluded_resources:
            continue

        # Resolve resource aliases and find matching files
        implemented_name = resource_aliases.get(resource, resource)
        candidates = {implemented_name, implemented_name.removesuffix("s"), f"{implemented_name}s"}
        matched_files: list[Path] = []
        for candidate in candidates:
            matched_files.extend(resource_files.get(candidate, []))

        if not matched_files:
            continue  # No resource file — _coverage_gaps handles this

        # Check if any resource file contains the action string
        found = False
        for file_path in matched_files:
            if file_path not in file_contents:
                try:
                    file_contents[file_path] = file_path.read_text()
                except OSError:
                    continue
            if action in file_contents[file_path]:
                found = True
                break

        if not found:
            issues.append(
                _type_issue(
                    "warning",
                    resource,
                    f"Spec action ':{action}' (path: {spec_path}) not found in any resource file for '{resource}'",
                )
            )

    return issues


def _changed_openapi_resources(diff: dict[str, Any]) -> set[str]:
    resources: set[str] = set()
    for endpoint in diff["endpoints"]["added"]:
        resources.add(_resource_name_for_path(endpoint["path"]))
    for endpoint in diff["endpoints"]["modified"]:
        resources.add(_resource_name_for_path(endpoint["endpoint"]["path"]))
    return resources


def _entries_for_spec(config: ToolkitConfig, spec_name: str) -> list[ManifestEntry]:
    return [entry for entry in config.manifest.types.values() if entry.spec == spec_name]


def _lookup_entries(config: ToolkitConfig, name: str, spec_name: str | None) -> list[ManifestEntry]:
    if name in config.manifest.types:
        entry = config.manifest.types[name]
        if not spec_name or entry.spec == spec_name:
            return [entry]

    entries = list(config.manifest.types.values())
    if spec_name:
        entries = [entry for entry in entries if entry.spec == spec_name]

    matches = [
        entry
        for entry in entries
        if entry.schema_name == name or entry.dart_class == name
    ]
    if len(matches) > 1 and not spec_name:
        candidates = ", ".join(sorted(entry.key for entry in matches))
        raise ToolkitError(
            f"Type '{name}' is ambiguous across specs. Use --spec-name or an exact manifest key. Candidates: {candidates}"
        )
    return matches


def _resolve_entry(config: ToolkitConfig, name: str, spec_name: str | None) -> ManifestEntry:
    matches = _lookup_entries(config, name, spec_name)
    if not matches:
        raise ToolkitError(f"Unknown type '{name}'")
    if len(matches) > 1:
        candidates = ", ".join(sorted(entry.key for entry in matches))
        raise ToolkitError(f"Type '{name}' is ambiguous. Candidates: {candidates}")
    return matches[0]


def _resolve_selected_spec_name(
    config: ToolkitConfig,
    requested_spec_name: str | None,
    *,
    type_name: str | None = None,
) -> str:
    if requested_spec_name:
        return config.get_spec(requested_spec_name)[0]
    if type_name:
        return _resolve_entry(config, type_name, None).spec
    return config.get_spec(None)[0]


def _manifest_keys_for_schema(config: ToolkitConfig, schema_name: str, spec_name: str) -> list[str]:
    return [
        entry.key
        for entry in _entries_for_spec(config, spec_name)
        if entry.schema_name == schema_name or entry.key == schema_name
    ]


def _changed_type_names(config: ToolkitConfig, diff: dict[str, Any]) -> list[str]:
    if config.manifest.surface == "openapi":
        names = [item["name"] for item in diff["schemas"]["added"]]
        names.extend(item["schema"]["name"] for item in diff["schemas"]["modified"])
        names.extend(item["name"] for item in diff["schemas"]["removed"])
        return sorted(set(names))
    names = []
    for group in ("client_messages", "server_messages", "config_types", "enums"):
        names.extend(diff[group]["added"])
        names.extend(item["name"] for item in diff[group]["modified"])
        names.extend(diff[group]["removed"])
    return sorted(set(names))


def _type_issue(level: str, name: str, message: str, *, file: str | None = None) -> dict[str, Any]:
    issue = {"level": level, "name": name, "message": message}
    if file:
        issue["file"] = file
    return issue


def _nullable_object(schema: dict[str, Any]) -> dict[str, Any] | None:
    """Only unwrap one concrete object paired with an explicit null."""
    for key in ("anyOf", "oneOf"):
        branches = schema.get(key, [])
        if len(branches) != 2 or {"type": "null"} not in branches:
            continue
        for branch in branches:
            if branch.get("type") == "object":
                return branch
    return None


def _openapi_property_info(schema: dict[str, Any], schema_name: str) -> dict[str, dict[str, Any]]:
    all_schemas = schema.get("components", {}).get("schemas", {})
    results: dict[str, dict[str, Any]] = {}
    required: set[str] = set()
    seen: set[str] = set()

    def visit(raw: dict[str, Any]) -> None:
        ref = raw.get("$ref")
        if isinstance(ref, str) and ref.startswith("#/components/schemas/") and ref not in seen:
            seen.add(ref)
            visit(all_schemas.get(_resolve_ref(ref), {}))
        required.update(raw.get("required", []))
        for name, prop in raw.get("properties", {}).items():
            info = _parse_openapi_property(prop, required, name)
            # Nullable components such as ResponseError are also nullable
            # when referenced by a required property without sibling constraints.
            if (prop.get("$ref", "").startswith("#/components/schemas/")
                    and prop.keys() <= {"$ref", "description", "title"}):
                target = all_schemas.get(_resolve_ref(prop["$ref"]), {})
                if target.keys() - {"description", "title"} in ({"anyOf"}, {"oneOf"}):
                    info["nullable"] = _nullable_object(target) is not None
            if name in results:
                info["nullable"] &= results[name]["nullable"]
            results[name] = info
        for item in raw.get("allOf", []):
            visit(item)
        inner = _nullable_object(raw)
        if inner:
            visit(inner)

    visit(all_schemas.get(schema_name, {}))
    for name in required & results.keys():
        results[name]["required"] = True
    return results


def _resolve_union_branch(branch: dict[str, Any]) -> dict[str, Any]:
    """Unwrap allOf/oneOf/anyOf single-item wrappers to get the effective ref/type.

    Only unwraps when there is exactly one non-null branch. Multi-item allOf
    (composition / extension patterns) is left as-is — it is indeterminate and
    must not be collapsed to the first $ref.
    """
    for key in ("allOf", "oneOf", "anyOf"):
        if key in branch:
            inner = [item for item in branch[key] if item.get("type") != "null"]
            if len(inner) == 1:
                return _resolve_union_branch(inner[0])
    return branch


def _flatten_union_branches(branches: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """Recursively expand nested oneOf/anyOf wrappers into a flat list of leaf branches.

    Multi-item allOf is treated as indeterminate and is NOT expanded, because it
    represents composition / extension, not a discriminated union.
    """
    result: list[dict[str, Any]] = []
    for branch in branches:
        resolved = _resolve_union_branch(branch)
        expanded = False
        for key in ("oneOf", "anyOf"):
            if key in resolved:
                inner = [b for b in resolved[key] if b.get("type") != "null"]
                if len(inner) >= 2:
                    result.extend(_flatten_union_branches(inner))
                    expanded = True
                    break
        if not expanded:
            result.append(resolved)
    return result


def _parse_openapi_property(prop: dict[str, Any], required: set[str], name: str) -> dict[str, Any]:
    raw_type = prop.get("type")
    # OpenAPI 3.1 allows type to be a list (e.g. ["integer", "null"]).
    # Presence of "null" in the list means the field's value may be null;
    # required-ness is determined solely by the schema's required list.
    # OpenAPI 3.0 spells the same thing with a separate `nullable: true` boolean,
    # so honor it too — otherwise required+nullable fields look required+non-nullable.
    type_list_has_null = isinstance(raw_type, list) and "null" in raw_type
    info: dict[str, Any] = {
        "required": name in required,
        # value can be null (orthogonal to required); covers both 3.1 type-unions
        # and the 3.0 `nullable: true` flag
        "nullable": type_list_has_null or prop.get("nullable") is True,
        "type": raw_type,
        "ref": None,
        "items": prop.get("items"),
        "union_refs": [],
        "union_types": [],
        "union_branch_count": 0,  # total flat branches, including indeterminate allOf leaves
    }
    if "$ref" in prop:
        info["ref"] = _resolve_ref(prop["$ref"])
        return info
    if "anyOf" in prop:
        non_null = [_resolve_union_branch(item) for item in prop["anyOf"] if item.get("type") != "null"]
        if any(item.get("type") == "null" for item in prop["anyOf"]):
            info["nullable"] = True
        # Flatten nested oneOf/anyOf wrappers before counting branches so that
        # anyOf: [{oneOf: [A, B]}, null] is recognised as a 2-branch union.
        # union_branch_count uses len(flat) so indeterminate allOf leaves are
        # still counted even though they don't contribute to union_refs/types.
        flat = _flatten_union_branches(non_null)
        info["union_refs"] = [_resolve_ref(item["$ref"]) for item in flat if "$ref" in item]
        info["union_types"] = [item.get("type") for item in flat if "type" in item and "$ref" not in item]
        info["union_branch_count"] = len(flat)
        if non_null:
            first = non_null[0]
            if "$ref" in first:
                info["ref"] = _resolve_ref(first["$ref"])
            else:
                info["type"] = first.get("type")
                info["items"] = first.get("items")
        return info
    if "oneOf" in prop:
        non_null = [_resolve_union_branch(item) for item in prop["oneOf"] if item.get("type") != "null"]
        if any(item.get("type") == "null" for item in prop["oneOf"]):
            info["nullable"] = True
        flat = _flatten_union_branches(non_null)
        info["union_refs"] = [_resolve_ref(item["$ref"]) for item in flat if "$ref" in item]
        info["union_types"] = [item.get("type") for item in flat if "type" in item and "$ref" not in item]
        info["union_branch_count"] = len(flat)
        if len(non_null) == 1:
            first = non_null[0]
            if "$ref" in first:
                info["ref"] = _resolve_ref(first["$ref"])
            else:
                info["type"] = first.get("type")
                info["items"] = first.get("items")
        return info
    if "allOf" in prop:
        non_null = [item for item in prop["allOf"] if item.get("type") != "null"]
        if len(non_null) > 1:
            info["allof_composed"] = True  # composition — actual Dart type is indeterminate
        for item in prop["allOf"]:
            if "$ref" in item:
                info["ref"] = _resolve_ref(item["$ref"])
                break
    return info


def _resolve_openapi31_type(type_value: Any) -> str | None:
    """Normalize an OpenAPI 3.1 type value to a scalar string.

    OpenAPI 3.1 allows ``type`` to be a list (e.g. ``["integer", "null"]``).
    Returns the single non-null type if there is exactly one, otherwise None.
    Scalar strings (OpenAPI 3.0 style) are returned as-is.
    """
    if isinstance(type_value, str):
        return type_value
    if not isinstance(type_value, list):
        return None
    non_null = [t for t in type_value if t != "null"]
    return non_null[0] if len(non_null) == 1 else None


def _expected_dart_type(
    prop_info: dict[str, Any],
    config: ToolkitConfig,
    spec_name: str,
) -> str | None:
    """Return expected Dart type, '__union__' for multi-type unions, or None if indeterminate."""
    # Check union branches first — a multi-branch union should return __union__
    # even when info["ref"] is set (anyOf fallback sets ref to the first item).
    # union_branch_count is len(flat) which includes indeterminate allOf leaves
    # that don't contribute to union_refs/union_types but are still real branches.
    union_refs = prop_info.get("union_refs", [])
    union_types = prop_info.get("union_types", [])
    total_branches = max(len(union_refs) + len(union_types), prop_info.get("union_branch_count", 0))
    if total_branches >= 2:
        return "__union__"

    # Multi-item allOf is composition (extension / mixin), not a simple ref — indeterminate.
    if prop_info.get("allof_composed"):
        return None

    # Direct $ref → alias-aware lookup
    if prop_info.get("ref"):
        ref_name = prop_info["ref"]
        matches = _lookup_entries(config, ref_name, spec_name)
        if not matches:
            matches = _lookup_entries(config, ref_name, None)
        if matches:
            return matches[0].dart_class
        return ref_name

    spec_type = prop_info.get("type")
    # OpenAPI 3.1 allows type to be a list (e.g. ["integer", "null"]).
    # 2+ non-null entries is a union; a single non-null entry is a nullable scalar.
    if isinstance(spec_type, list):
        non_null = [t for t in spec_type if t != "null"]
        if len(non_null) >= 2:
            return "__union__"
        spec_type = _resolve_openapi31_type(spec_type)
    type_mappings = config.manifest.type_mappings
    if spec_type and spec_type in type_mappings:
        # Inline objects (type: "object" without $ref) are indeterminate —
        # the Dart code may use a wrapper class, Map, or a typed alias.
        if spec_type == "object":
            return None
        if spec_type == "array":
            items = prop_info.get("items")
            if not items:
                return None  # untyped array — indeterminate
            container = type_mappings["array"]
            # Websocket schemas may express items as a bare string — either a
            # primitive type name (e.g. "string") or a schema reference (e.g.
            # "Tool"). Normalize to a dict using the appropriate key so that the
            # ref-lookup path in _expected_dart_type can resolve schema references.
            if isinstance(items, str):
                items = {"type": items} if items in _OPENAPI_BUILTIN_TYPES else {"$ref": items}
            # Parse the items schema through _parse_openapi_property so that
            # anyOf/oneOf/allOf wrappers on item schemas (e.g. anyOf: [{$ref: Foo}, null])
            # are fully unwrapped before the recursive type resolution.
            item_prop_info = _parse_openapi_property(items, set(), "_item")
            item_type = _expected_dart_type(item_prop_info, config, spec_name)
            if item_type is None:
                return None  # indeterminate item type
            # Union items: keep the array shape so comparison can warn on Object/dynamic items.
            return f"{container}<{item_type}>"
        return type_mappings[spec_type]

    return None


def _websocket_property_info(schema: dict[str, Any], entry: ManifestEntry) -> dict[str, dict[str, Any]]:
    type_name = entry.schema_name
    if entry.kind == "message_client":
        raw = schema.get("message_types", {}).get("client", {}).get(type_name, {})
        return raw.get("fields", {})
    if entry.kind == "message_server":
        raw = schema.get("message_types", {}).get("server", {}).get(type_name, {})
        return raw.get("fields", {})
    raw = schema.get("config_types", {}).get(type_name, {})
    return raw.get("fields", {})


def _select_entries(config: ToolkitConfig, spec_name: str, scope: str, type_name: str | None, diff: dict[str, Any] | None = None) -> tuple[list[ManifestEntry], list[dict[str, Any]]]:
    issues: list[dict[str, Any]] = []
    entries = _entries_for_spec(config, spec_name)
    if scope == "type":
        if not type_name:
            raise ToolkitError("--type-name is required when --scope type is used")
        return [_resolve_entry(config, type_name, spec_name)], issues
    if scope == "critical":
        return [entry for entry in entries if "critical" in entry.tags], issues
    if scope == "changed":
        changed = _changed_type_names(config, diff or {})
        selected: list[ManifestEntry] = []
        for name in changed:
            mapped = [entry for entry in entries if entry.schema_name == name or entry.key == name]
            if mapped:
                selected.extend(mapped)
            else:
                issues.append(_type_issue("error", name, "Changed type is missing a manifest entry"))
        return selected, issues
    return [entry for entry in entries if entry.kind != "skip"], issues


def _constant_getter_fields(class_block: str) -> set[str]:
    return set(re.findall(r"\bget\s+(\w+)\s*=>", class_block))


def _inherited_member_fields(class_block: str) -> set[str]:
    names = set(re.findall(r"\bsuper\.(\w+)\b", class_block))
    for match in re.finditer(r"\bsuper\s*\(([^)]*)\)", class_block, re.DOTALL):
        names.update(re.findall(r"(\w+)\s*:", match.group(1)))
    return names


def _decoder_initializers(block: str, name: str) -> dict[str, str]:
    """Recognize assignments in a named generative constructor forwarding JSON."""
    if ".fromJson(super.json)" not in block:
        return {}
    code, strings = _dart_code_and_literals(block, mark_strings=True)
    start = re.search(rf"(?m)^  {re.escape(name)}\.fromJson\(super\.json\)\s*:", code)
    if not start:
        return {}
    result = {}
    literals = dict(strings)
    # Only give credit for a field initialized from its exact wire key.
    initializers = code[start.end():].split(";", 1)[0].split("{", 1)[0]
    pattern = r"(?m)^\s*([a-zA-Z_]\w*)\s*=\s*(?:\w+\(\s*json,\s*(@)\s*,|json\[(@)\s*\])"
    for match in re.finditer(pattern, initializers):
        value = literals.get(start.end() + match.start(2 if match[2] else 3))
        if value:
            result[match[1]] = value
    return result


def _delegated_map_keys(body: str) -> set[str] | None:
    """Recognize outer literal keys, including collection-if entries."""
    code, strings = _dart_code_and_literals(body, mark_strings=True)
    opening = re.match(r"\s*=>\s*\{", code)
    if not opening:
        return None
    values = dict(strings)
    keys = set()
    start = opening.end()
    condition = False
    depth = 1
    for index in range(start, len(code)):
        char = code[index]
        if depth == 1:
            if char == ",":
                start = index + 1
            elif index in values and not code[start:index].strip() and code[index + 1:].lstrip().startswith(":"):
                keys.add(values[index])
            elif char == "(":
                condition = code[start:index].strip() == "if"
        depth += (char in "{[(") - (char in "}])")
        if depth == 0:
            break
        if char == ")" and depth == 1 and condition:
            start = index + 1
    return keys


def _check_field_methods(
    entry: ManifestEntry, file_path: Path, fields: set[str], constant_fields: set[str],
    *, initializers: dict[str, str] | None = None, wire_names: dict[str, str] | None = None,
) -> list[dict[str, Any]]:
    content = read_text(file_path)
    class_block = extract_class_block(content, entry.dart_class)
    issues: list[dict[str, Any]] = []
    required_methods = {"fromJson", "toJson", "copyWith"}
    map_type = r"Map<String,\s*(?:dynamic|Object\??)>"
    methods = {
        "fromJson": extract_method_body(class_block, rf"factory\s+{re.escape(entry.dart_class)}\.fromJson"),
        "toJson": extract_method_body(class_block, rf"(?:{map_type}|Object)\s+toJson\b"),
        "copyWith": extract_method_body(class_block, r"\bcopyWith\s*\("),
        "operator ==": extract_method_body(class_block, r"operator\s*=="),
        "hashCode": extract_method_body(class_block, r"hashCode\s*=>"),
        # A conversion in a serializer can precede the actual declaration.
        "toString": extract_method_body(class_block, r"\bString\s+toString\s*\(\s*\)\s*(?==>|{)"),
    }
    if initializers and not methods["fromJson"]:
        methods["fromJson"] = " ".join(initializers)
    # Follow the local zero-argument map factory used by snapshot encoders.
    # An unrelated helper elsewhere in the file cannot satisfy the check.
    delegated_keys = None
    encoder = methods["toJson"]
    if encoder:
        masked, _ = _dart_code_and_literals(encoder, mark_strings=True)
        delegate = re.fullmatch(
            r"\s*=>\s*(?:responsesWireJson\(\s*this\s*,\s*(_\w+)\s*,?\s*\)|(_\w+)\(\s*\))\s*",
            masked,
        )
        if delegate:
            helper = delegate[1] or delegate[2]
            code, _ = _dart_code_and_literals(class_block, mark_strings=True)
            pattern = rf"\b{map_type}\s+{helper}\s*\(\s*\)\s*(?==>|{{)"
            if match := re.search(pattern, code):
                body = extract_method_body(class_block[match.start():], pattern)
                delegated_keys = _delegated_map_keys(body)
    effective_fields = fields - constant_fields
    if not effective_fields:
        # Const singleton sealed variant — no data fields means no fromJson/copyWith needed.
        # Still require toJson for serialization.
        if not methods.get("toJson"):
            issues.append(_type_issue("error", entry.key, "Missing toJson implementation", file=entry.file))
        return issues
    # Build (camelCase, snake_case) pairs for fromJson/toJson — at least one variant must appear.
    # This supports both packages that use snake_case JSON keys and those that use camelCase.
    json_key_alternatives = [(field, snake_case(field)) for field in effective_fields]
    for method_name, body in methods.items():
        if not body:
            if method_name in required_methods:
                issues.append(
                    _type_issue(
                        "error",
                        entry.key,
                        f"Missing {method_name} implementation",
                        file=entry.file,
                    )
                )
            continue
        if method_name == "toJson" and delegated_keys is not None:
            missing = {
                field for field in effective_fields
                if (wire_names or {}).get(field, snake_case(field)) not in delegated_keys
            }
        elif method_name in {"copyWith", "operator ==", "hashCode", "toString"}:
            # These methods reference Dart field names directly (always camelCase)
            missing = contains_all_names(body, effective_fields)
        else:
            # fromJson and toJson: accept either camelCase or snake_case JSON key
            missing = {
                camel
                for camel, snake in json_key_alternatives
                if not re.search(rf"\b{re.escape(camel)}\b", body)
                and not re.search(rf"\b{re.escape(snake)}\b", body)
            }
        if missing:
            issues.append(
                _type_issue(
                    "error" if method_name in required_methods else "warning",
                    entry.key,
                    f"{method_name} does not reference all expected fields: {', '.join(sorted(missing))}",
                    file=entry.file,
                )
            )
    return issues


def _verify_extension_entry(config: ToolkitConfig, entry: ManifestEntry) -> list[dict[str, Any]]:
    file_path = config.resolve_package_path(entry.file)
    if not file_path.exists():
        return [_type_issue("error", entry.key, f"Missing Dart file: {entry.file}", file=entry.file)]

    content = read_text(file_path)
    issues: list[dict[str, Any]] = []
    if entry.dart_class not in content:
        issues.append(
            _type_issue(
                "error",
                entry.key,
                f"Extension class '{entry.dart_class}' is not referenced in {entry.file}",
                file=entry.file,
            )
        )
    parent_names = _parent_reference_names(_entries_for_spec(config, entry.spec), entry.parent)
    if entry.parent and not any(parent_name in content for parent_name in parent_names):
        issues.append(
            _type_issue(
                "error",
                entry.key,
                f"Extension parent '{entry.parent}' is not referenced in {entry.file}",
                file=entry.file,
            )
        )
    return issues


def _known_concrete_types(config: ToolkitConfig) -> set[str]:
    """Return Dart class names that are known-concrete (non-union-parent) types.

    Used by type-mismatch checks to distinguish between 'unknown sealed type'
    (silent) and 'known concrete type used where a sealed union is expected' (info).
    Computed once per entry and passed into per-field helpers.
    """
    dart_class_for = {k: e.dart_class for k, e in config.manifest.types.items()}
    union_parent_classes = (
        {e.dart_class for e in config.manifest.types.values() if e.kind == "sealed_parent"}
        | {dart_class_for.get(e.parent, e.parent) for e in config.manifest.types.values()
           if e.parent and e.kind in ("sealed_variant", "skip")}
    )
    return set(config.manifest.type_mappings.values()) | {
        e.dart_class for e in config.manifest.types.values()
        if e.dart_class not in union_parent_classes
    }


def _type_issues_for_field(
    name: str,
    actual: str,
    expected_type: str,
    entry_key: str,
    entry_file: str,
    known_concrete: set[str],
) -> list[dict[str, Any]]:
    """Return type-mismatch issues for a single field given its expected and actual Dart types.

    ``expected_type`` must not be None — callers should guard before calling.
    The ``[\\w.]+`` regex accepts dotted type prefixes (e.g. ``pkg.BuiltList<Foo>``).
    """
    issues: list[dict[str, Any]] = []
    if expected_type == "__union__":
        if actual in ("Object", "dynamic"):
            issues.append(_type_issue(
                "warning", entry_key,
                f"Property '{name}' is typed as '{actual}' but spec defines a "
                f"union (oneOf/anyOf/type-list) — consider a sealed Dart type",
                file=entry_file,
            ))
    elif "<__union__>" in expected_type:
        container_name = expected_type.split("<")[0]
        full_suggestion = expected_type.replace("__union__", "SomeSealedType")
        if actual in ("Object", "dynamic"):
            issues.append(_type_issue(
                "warning", entry_key,
                f"Property '{name}' is typed as '{actual}' but spec defines a list of "
                f"union items — consider '{full_suggestion}'",
                file=entry_file,
            ))
        elif actual.split("<")[0] == container_name:
            # Peel matching outer containers to reach the innermost divergence point,
            # handling nested union lists like List<List<__union__>>.
            # [\w.]+ accepts dotted type prefixes such as pkg.BuiltList<Foo>.
            inner_exp_m = re.match(r"^[\w.]+<(.+)>$", expected_type)
            act_inner_m = re.match(r"^[\w.]+<(.+)>$", actual)
            inner_exp = inner_exp_m.group(1) if inner_exp_m else ""
            item_actual = act_inner_m.group(1).rstrip("?") if act_inner_m else ""
            while "__union__" in inner_exp and item_actual:
                next_exp_base = inner_exp.split("<")[0]
                next_act_base = item_actual.split("<")[0]
                if next_act_base != next_exp_base:
                    break
                next_exp_m = re.match(r"^[\w.]+<(.+)>$", inner_exp)
                next_act_m = re.match(r"^[\w.]+<(.+)>$", item_actual)
                if not next_exp_m or not next_act_m:
                    break
                inner_exp = next_exp_m.group(1)
                item_actual = next_act_m.group(1).rstrip("?")
            if "__union__" in inner_exp:
                if not item_actual:
                    # Bare container without generic arg (e.g. List instead of List<X>).
                    # Use the full expected shape so nested containers give the right hint
                    # (e.g. List<List<SomeSealedType>> instead of just List<SomeSealedType>).
                    issues.append(_type_issue(
                        "info", entry_key,
                        f"Property '{name}' is typed as raw '{actual}' without a generic parameter; "
                        f"spec defines a list of union items — consider '{full_suggestion}'",
                        file=entry_file,
                    ))
                elif item_actual in ("Object", "dynamic"):
                    issues.append(_type_issue(
                        "warning", entry_key,
                        f"Property '{name}' item type is '{item_actual}' but spec defines "
                        f"union items — consider a sealed Dart type for items",
                        file=entry_file,
                    ))
                elif item_actual and item_actual in known_concrete:
                    issues.append(_type_issue(
                        "info", entry_key,
                        f"Property '{name}' item type is '{item_actual}' but spec defines "
                        f"union items — consider a sealed Dart type for items",
                        file=entry_file,
                    ))
                elif item_actual and "<" in inner_exp:
                    # inner container diverged (e.g. Set<TypeA> where List<__union__> expected)
                    issues.append(_type_issue(
                        "info", entry_key,
                        f"Property '{name}' item container is '{item_actual.split('<')[0]}' "
                        f"but spec suggests '{inner_exp.split('<')[0]}<...>' (list of union items)",
                        file=entry_file,
                    ))
        else:
            issues.append(_type_issue(
                "info", entry_key,
                f"Property '{name}' is typed as '{actual}' "
                f"but spec suggests '{container_name}<...>' (list of union items)",
                file=entry_file,
            ))
    else:
        if actual in ("Object", "dynamic"):
            issues.append(_type_issue(
                "warning", entry_key,
                f"Property '{name}' is typed as '{actual}' but spec references "
                f"'{expected_type}' — consider using the specific Dart type",
                file=entry_file,
            ))
        elif actual != expected_type:
            actual_base = actual.split("<")[0]
            expected_base = expected_type.split("<")[0]
            if actual_base != expected_base:
                issues.append(_type_issue(
                    "info", entry_key,
                    f"Property '{name}' is typed as '{actual}' "
                    f"but spec suggests '{expected_type}'",
                    file=entry_file,
                ))
            elif actual != expected_type:
                issues.append(_type_issue(
                    "info", entry_key,
                    f"Property '{name}' generic parameter mismatch: "
                    f"'{actual}' vs expected '{expected_type}'",
                    file=entry_file,
                ))
    return issues


def _field_expectation(prop, actual, config, spec_name):
    expected = _expected_dart_type(prop, config, spec_name)
    # JSON Schema number admits both integers and fractional values. Only
    # relax the double suggestion for a direct numeric schema, never an
    # integer, a named component or an unrelated container.
    if (config.manifest.surface == "openapi" and actual == "num" and expected == "double"
            and not prop.get("ref") and _resolve_openapi31_type(prop.get("type")) == "number"):
        return "num"
    return expected


def _verify_field_types(
    config: ToolkitConfig,
    spec_payload: dict[str, Any],
    entry: ManifestEntry,
) -> list[dict[str, Any]]:
    """Run only type-comparison checks on an entry's fields (no missing-field or method checks)."""
    if not entry.file:
        return []
    file_path = config.resolve_package_path(entry.file)
    if not file_path.exists():
        return []
    if config.manifest.surface == "openapi":
        props = _openapi_property_info(spec_payload, entry.schema_name)
    else:
        props = _websocket_property_info(spec_payload, entry)
    if not props:
        return []
    fields = extract_fields(file_path, entry.dart_class)
    excluded = set(entry.excluded_properties)
    known_concrete = _known_concrete_types(config)
    issues: list[dict[str, Any]] = []
    for name, prop in props.items():
        if name in excluded:
            continue
        field_name = camel_case(name)
        dart_field = fields.get(field_name)
        if dart_field is None:
            continue
        expected_type = _field_expectation(prop, dart_field.dart_type, config, entry.spec)
        if expected_type is None:
            continue
        issues.extend(_type_issues_for_field(
            name, dart_field.dart_type, expected_type, entry.key, entry.file, known_concrete,
        ))
    return issues


def _verify_object_entry(config: ToolkitConfig, spec_payload: dict[str, Any], entry: ManifestEntry) -> list[dict[str, Any]]:
    if entry.kind == "extension" and not entry.schema:
        return _verify_extension_entry(config, entry)

    file_path = config.resolve_package_path(entry.file)
    if not file_path.exists():
        return [_type_issue("error", entry.key, f"Missing Dart file: {entry.file}", file=entry.file)]

    if config.manifest.surface == "openapi":
        props = _openapi_property_info(spec_payload, entry.schema_name)
    else:
        props = _websocket_property_info(spec_payload, entry)

    if not props:
        return [_type_issue("error", entry.key, f"No spec fields found for '{entry.schema_name}'", file=entry.file)]

    # For sealed_variant entries, auto-exclude discriminator fields from all
    # ancestor sealed_parent entries. This handles nested hierarchies like
    # UserMessageItem → MessageItem (role) → Item (type), where both 'type'
    # and 'role' are dispatch constants, not stored fields on the leaf variant.
    excluded = set(entry.excluded_properties)
    if entry.kind == "sealed_variant" and entry.parent:
        current_parent_key = entry.parent
        visited: set[str] = set()
        while current_parent_key and current_parent_key not in visited:
            visited.add(current_parent_key)
            parent_entry = config.manifest.types.get(current_parent_key)
            if not parent_entry:
                break
            if parent_entry.discriminator:
                discriminator_field = parent_entry.discriminator.get("field")
                if discriminator_field:
                    excluded.add(discriminator_field)
            current_parent_key = parent_entry.parent

    fields = extract_fields(file_path, entry.dart_class)
    content = read_text(file_path)
    class_block = extract_class_block(content, entry.dart_class)
    initializers = _decoder_initializers(class_block, entry.dart_class)
    constant_fields = _constant_getter_fields(class_block)
    inherited_fields = _inherited_member_fields(class_block)
    known_concrete = _known_concrete_types(config)
    issues: list[dict[str, Any]] = []
    wire_names: dict[str, str] = {}
    for name, prop in props.items():
        if name in excluded:
            continue
        field_name = camel_case(name)
        if "." in name:
            flattened = camel_case(name.replace(".", "_"))
            if initializers.get(flattened) == name and flattened in fields:
                field_name = flattened
        wire_names[field_name] = name
        if field_name not in fields and field_name not in constant_fields and field_name not in inherited_fields:
            issues.append(_type_issue("error", entry.key, f"Missing property '{name}'", file=entry.file))
            continue
        dart_field = fields.get(field_name)
        required = bool(prop.get("required", False))
        nullable = bool(prop.get("nullable", False))
        if dart_field is not None:
            if required and not nullable and dart_field.is_nullable:
                issues.append(_type_issue("error", entry.key, f"Property '{name}' is required in spec but nullable in Dart", file=entry.file))
            if not required and not dart_field.is_nullable and config.manifest.surface == "openapi":
                issues.append(_type_issue("info", entry.key, f"Property '{name}' is optional in spec but non-nullable in Dart", file=entry.file))
            expected_type = _field_expectation(prop, dart_field.dart_type, config, entry.spec)
            if expected_type is not None:
                issues.extend(_type_issues_for_field(
                    name, dart_field.dart_type, expected_type, entry.key, entry.file, known_concrete,
                ))

    initialized = {
        field: key for field, key in initializers.items()
        if key in props and camel_case(key.replace(".", "_")) == field
    }
    issues.extend(_check_field_methods(
        entry, file_path, set(wire_names), constant_fields, initializers=initialized, wire_names=wire_names,
    ))

    # Check open-object handling: schemas with additionalProperties: true
    # must have an overflow field to preserve extra keys.
    all_schemas = spec_payload.get("components", {}).get("schemas", {})
    raw_schema = all_schemas.get(entry.schema_name, {})
    additional_props = raw_schema.get("additionalProperties")
    is_open = additional_props is True or isinstance(additional_props, dict)
    if is_open and config.manifest.surface == "openapi":
        overflow_field_names = {"extra", "additionalProperties", "overflow"}
        all_field_names = set(fields.keys()) | inherited_fields | constant_fields
        has_overflow = bool(overflow_field_names & all_field_names)
        if not has_overflow:
            issues.append(_type_issue(
                "error",
                entry.key,
                f"Schema '{entry.schema_name}' allows additionalProperties "
                f"but Dart class '{entry.dart_class}' has no overflow field "
                f"(expected one of: {', '.join(sorted(overflow_field_names))})",
                file=entry.file,
            ))

    return issues


def _direct_dart_supertypes(header: str) -> set[str]:
    # Generic arguments and type-parameter bounds are not direct supertypes.
    masked = []
    depth = 0
    for char in header:
        if char == "<":
            depth += 1
            masked.append(" ")
        elif char == ">":
            depth -= 1
            masked.append(" ")
        else:
            masked.append(" " if depth else char)
    header = "".join(masked)
    parents: set[str] = set()
    for match in re.finditer(r"\b(?:extends|implements)\s+(.+?)(?=\b(?:with|implements|extends|on)\b|$)", header):
        start = 0
        depth = 0
        segment = match.group(1)
        for index, char in enumerate(segment + ","):
            depth += (char == "<") - (char == ">")
            if char == "," and depth == 0:
                name = re.match(r"\s*([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)", segment[start:index])
                if name:
                    parents.add(name.group(1))
                start = index + 1
    return parents


def _enum_declaration_evidence(
    config: ToolkitConfig,
    entry: ManifestEntry,
    path: Path,
    class_index: dict[str, list[Path]],
    cache: dict[tuple[Path, str], Any],
) -> tuple[str, str, set[str]] | None:
    def declaration(name: str, file: Path):
        key = (file, name)
        if key not in cache:
            cache[key] = extract_dart_declaration(read_text(file), name)
        return cache[key]

    root = declaration(entry.dart_class, path)
    if root is None:
        return None
    code = [root.code]
    literals = set(root.literals)
    if root.kind == "sealed":
        if not class_index:
            class_index = _dart_class_index(config)
        # A sealed representation may put its fixed wire getters in separate
        # variant files. Only actual extends/implements relationships contribute.
        pending = [entry.dart_class]
        seen = set(pending)
        while pending:
            parent = pending.pop()
            for name, files in class_index.items():
                if name in seen:
                    continue
                for file in files:
                    child = declaration(name, file)
                    if child is None:
                        continue
                    header = child.code.split("{", 1)[0]
                    if parent not in _direct_dart_supertypes(header):
                        continue
                    seen.add(name)
                    pending.append(name)
                    code.append(child.code)
                    literals.update(child.literals)
    return root.kind, "\n".join(code), literals


def _verify_enum_entry(
    config: ToolkitConfig,
    spec_payload: dict[str, Any],
    entry: ManifestEntry,
    *,
    schema_records: dict[str, Any] | None = None,
    class_index: dict[str, list[Path]] | None = None,
    declaration_cache: dict[tuple[Path, str], Any] | None = None,
    require_fallback: bool = True,
) -> list[dict[str, Any]]:
    file_path = config.resolve_package_path(entry.file)
    if not file_path.exists():
        return [_type_issue("error", entry.key, f"Missing Dart enum file: {entry.file}", file=entry.file)]
    evidence = _enum_declaration_evidence(
        config, entry, file_path, class_index or {}, declaration_cache if declaration_cache is not None else {},
    )
    if evidence is None:
        return [_type_issue("error", entry.key, f"Expected Dart declaration '{entry.dart_class}'", file=entry.file)]
    kind, code, literals = evidence
    if config.manifest.surface == "openapi":
        records = schema_records if schema_records is not None else _extract_openapi_schemas(spec_payload)
        values = records.get(entry.schema_name, {}).get("enum_values", [])
    else:
        values = spec_payload.get("enums", {}).get(entry.schema_name, {}).get("values", [])
    if not values and config.manifest.surface == "openapi":
        raw = spec_payload.get("components", {}).get("schemas", {}).get(entry.schema_name, {})
        if isinstance(raw.get("const"), str):
            values = [raw["const"]]
    if not values and entry.enum_values:
        values = entry.enum_values

    issues: list[dict[str, Any]] = []
    if not values:
        issues.append(_type_issue("error", entry.key, f"No enum values found in spec for '{entry.schema_name}'", file=entry.file))
    elif all(value is None for value in values):
        return [_type_issue("error", entry.key, f"Enum '{entry.schema_name}' has no non-null values to map", file=entry.file)]
    for value in values:
        if value is None:
            # A Dart enum value is nullable at its use site or in its codec.
            continue
        if isinstance(value, str):
            # Values must be exact literals in this representation. Actual Dart
            # enums can also serialize an implicit member name via .name.
            found = value in literals or (
                kind == "enum"
                and re.fullmatch(r"[A-Za-z_]\w*", value) is not None
                and value in dart_enum_constant_names(code)
            )
        elif isinstance(value, (int, float)):
            primitive = re.escape(json.dumps(value))
            found = re.search(rf"(?<![\w.$+-]){primitive}(?![\w.$])", code) is not None
        else:
            issues.append(_type_issue("error", entry.key, f"Enum value {value!r} is not a Dart scalar literal", file=entry.file))
            continue
        if not found:
            issues.append(_type_issue("error", entry.key, f"Enum value '{value}' not found in file", file=entry.file))
    # Value wrappers may preserve future raw strings and sealed request choices
    # need not invent an 'unknown' wire value. Keep true-enum fallback policy.
    if kind == "enum" and require_fallback and not any(
        fallback in literals or fallback in dart_enum_constant_names(code)
        for fallback in UNKNOWN_ENUM_FALLBACKS
    ):
        issues.append(_type_issue("error", entry.key, "Enum fallback value ('unknown' or 'unspecified') not found", file=entry.file))
    return issues


def _discover_untracked_string_enums(
    config: ToolkitConfig,
    spec_name: str,
    spec_payload: dict[str, Any],
    class_index: dict[str, list[Path]],
) -> tuple[list[ManifestEntry], list[dict[str, Any]], dict[str, Any]]:
    entries = _entries_for_spec(config, spec_name)
    excluded = set(config.get_spec(spec_name)[1].audit.excluded_schemas)
    aliases = config.get_spec(spec_name)[1].audit.schema_aliases
    discovered: list[ManifestEntry] = []
    issues: list[dict[str, Any]] = []
    unmatched: list[str] = []
    acknowledged: list[str] = []
    for name, schema in sorted(spec_payload.get("components", {}).get("schemas", {}).items()):
        values = [value for value in schema.get("enum", []) if value is not None]
        if not values or not all(isinstance(value, str) for value in values):
            continue
        if schema.get("type") not in (None, "string", ["string", "null"], ["null", "string"]):
            continue
        if name in excluded:
            continue
        mapped = [entry for entry in entries if entry.schema_name == name or entry.key == name]
        if mapped:
            # Explicit mappings (including intentional skips/contextual types)
            # have authority; never silently replace them with a guessed type.
            if any(entry.kind == "skip" for entry in mapped):
                acknowledged.append(name)
            continue
        target = aliases.get(name) or config.manifest.type_mappings.get(name) or name
        status, mapped_entry, class_name, path, _ = _resolve_schema_alias_match(config, spec_name, target, class_index)
        if mapped_entry is not None and mapped_entry.kind == "skip":
            acknowledged.append(name)
            continue
        if status == "ambiguous":
            issues.append(_type_issue("warning", name, "Enum declaration is ambiguous; add an explicit manifest mapping"))
            continue
        if status != "matched" or path is None or class_name is None:
            unmatched.append(name)
            continue
        discovered.append(ManifestEntry(
            key=name, spec=spec_name, kind="enum", dart_class=class_name,
            file=str(path.relative_to(config.package_root)), schema=name,
            note="Automatically discovered unchanged/untracked named string enum; no manifest mutation.",
        ))
    return discovered, issues, {
        "checked_untracked_enums": [entry.key for entry in discovered],
        "unmatched_enum_schemas": unmatched,
        "explicit_skips": acknowledged,
    }


def _discriminator_value_for_variant(mapping: dict[str, Any], variant: ManifestEntry) -> str | None:
    for key in (variant.schema_name, variant.dart_class):
        value = mapping.get(key)
        if isinstance(value, str):
            return value

    for discriminator_value, target in mapping.items():
        if not isinstance(discriminator_value, str) or not isinstance(target, str):
            continue
        target_name = _resolve_ref(target)
        if target_name in {variant.schema_name, variant.dart_class}:
            return discriminator_value

    return None


def _verify_sealed_parent(config: ToolkitConfig, entry: ManifestEntry, variants: list[ManifestEntry]) -> list[dict[str, Any]]:
    file_path = config.resolve_package_path(entry.file)
    if not file_path.exists():
        return [_type_issue("error", entry.key, f"Missing sealed parent file: {entry.file}", file=entry.file)]
    content = read_text(file_path)
    issues: list[dict[str, Any]] = []
    mapping = (entry.discriminator or {}).get("mapping", {}) if entry.discriminator else {}
    for variant in variants:
        if variant.dart_class not in content:
            issues.append(_type_issue("error", entry.key, f"Parent does not reference variant '{variant.dart_class}'", file=entry.file))
        discriminator_value = _discriminator_value_for_variant(mapping, variant)
        if discriminator_value and discriminator_value not in content:
            issues.append(_type_issue("error", entry.key, f"Parent does not reference discriminator value '{discriminator_value}'", file=entry.file))
    return issues


def _verify_sealed_parent_variant_coverage(
    entry: ManifestEntry,
    spec_payload: dict[str, Any],
    variants: list[ManifestEntry] | None = None,
    all_types: dict[str, ManifestEntry] | None = None,
) -> list[dict[str, Any]]:
    """Check that all spec union members referencing this sealed parent's variants are covered in the mapping."""
    mapping = (entry.discriminator or {}).get("mapping", {}) if entry.discriminator else {}
    if not mapping:
        return []

    # Build a lookup from Dart class names to schema names for cross-referencing.
    dart_to_schema: dict[str, str] = {}
    if variants:
        for v in variants:
            if v.dart_class and v.schema:
                dart_to_schema[v.dart_class] = v.schema

    # Collect all schema names referenced in the manifest mapping.
    # The mapping can be in raw OpenAPI format ({value: $ref}) or normalized ({schema/dart_class: value}).
    mapped_schemas: set[str] = set()
    for key, value in mapping.items():
        if isinstance(value, str):
            if value.startswith("#/"):
                mapped_schemas.add(_resolve_ref(value))
            else:
                # Key could be a schema name or a Dart class name.
                mapped_schemas.add(key)
                # Also add the schema name if the key is a Dart class name.
                if key in dart_to_schema:
                    mapped_schemas.add(dart_to_schema[key])

    # Include schemas from ancestor sealed parent mappings.
    # This handles hierarchical dispatch (e.g., Item → MessageItem → concrete messages)
    # where sibling types are handled by an ancestor's discriminator.
    if all_types:
        current = entry
        visited: set[str] = {current.key}
        while current.parent and current.parent not in visited:
            visited.add(current.parent)
            parent_entry = all_types.get(current.parent)
            # Stop only if the parent entry cannot be resolved; otherwise continue
            # walking up the chain, even if this particular parent lacks a discriminator.
            if not parent_entry:
                break
            if parent_entry.discriminator:
                # Build dart_to_schema for this ancestor's children.
                ancestor_dart_to_schema: dict[str, str] = {}
                for e in all_types.values():
                    if e.parent == parent_entry.key and e.dart_class and e.schema:
                        ancestor_dart_to_schema[e.dart_class] = e.schema
                parent_mapping = parent_entry.discriminator.get("mapping", {})
                for key, value in parent_mapping.items():
                    if isinstance(value, str):
                        if value.startswith("#/"):
                            mapped_schemas.add(_resolve_ref(value))
                        else:
                            mapped_schemas.add(key)
                            if key in ancestor_dart_to_schema:
                                mapped_schemas.add(ancestor_dart_to_schema[key])
            current = parent_entry

    if not mapped_schemas:
        return []

    all_schemas = spec_payload.get("components", {}).get("schemas", {})
    issues: list[dict[str, Any]] = []

    # Scan all spec schemas for anyOf/oneOf unions that reference any of the mapped schemas.
    for schema_name, schema_def in all_schemas.items():
        for union_key in ("oneOf", "anyOf"):
            union_items = schema_def.get(union_key, [])
            if not union_items:
                continue

            # Extract all $ref members from this union.
            union_members: set[str] = set()
            for item in union_items:
                if "$ref" in item:
                    union_members.add(_resolve_ref(item["$ref"]))

            if not union_members:
                continue

            # Check if this union references any of the sealed parent's mapped schemas.
            overlap = union_members & mapped_schemas
            if not overlap:
                continue

            # This union is related to our sealed parent — check for missing members.
            missing = union_members - mapped_schemas
            for member in sorted(missing):
                # Skip non-object union members (e.g., string enums) that cannot
                # participate in an object-field discriminator.
                member_schema = all_schemas.get(member, {})
                member_type = member_schema.get("type")
                # In OpenAPI 3.1, type can be an array (e.g., ["object", "null"]).
                if isinstance(member_type, list):
                    if "object" not in member_type:
                        continue
                elif member_type and member_type != "object":
                    continue
                issues.append(
                    _type_issue(
                        "warning",
                        entry.key,
                        f"Spec union '{schema_name}' has member '{member}' "
                        f"not in '{entry.key}' discriminator mapping",
                        file=entry.file,
                    )
                )

    return issues


def _sealed_parent_reference_map(entries_for_spec: list[ManifestEntry]) -> dict[str, ManifestEntry]:
    references: dict[str, ManifestEntry] = {}
    for entry in entries_for_spec:
        if entry.kind != "sealed_parent":
            continue
        references[entry.key] = entry
        references[entry.dart_class] = entry
    return references


def _parent_reference_names(entries_for_spec: list[ManifestEntry], parent_name: str | None) -> set[str]:
    if not parent_name:
        return set()
    names = {parent_name}
    for candidate in entries_for_spec:
        if parent_name in {candidate.key, candidate.dart_class}:
            names.add(candidate.key)
            names.add(candidate.dart_class)
    return {name for name in names if name}


def _sealed_parents_to_verify(selected: list[ManifestEntry], entries_for_spec: list[ManifestEntry]) -> list[ManifestEntry]:
    parent_references = _sealed_parent_reference_map(entries_for_spec)
    parents: dict[str, ManifestEntry] = {}
    for entry in selected:
        if entry.kind == "sealed_parent":
            parents[entry.key] = entry
        elif entry.parent and entry.parent in parent_references:
            parent = parent_references[entry.parent]
            parents[parent.key] = parent
    return list(parents.values())


def _schema_inventory(payload, entries):
    """Report unbound names separately from transitively referenced components."""
    schemas = payload.get("components", {}).get("schemas", {})
    bound = {entry.schema_name for entry in entries} & schemas.keys()
    pending = list(bound)
    reachable = set(bound)
    while pending:
        for name in _iter_schema_refs(schemas[pending.pop()]):
            if name in schemas and name not in reachable:
                pending.append(name)
                reachable.add(name)
    return {
        "bound_count": len(bound),
        "nested_only": sorted(reachable - bound),
        "unmapped": sorted(schemas.keys() - reachable),
    }


def _implementation_coverage_summary(entries_for_spec: list[ManifestEntry], selected: list[ManifestEntry]) -> dict[str, Any]:
    all_skipped_keys = sorted(entry.key for entry in entries_for_spec if entry.kind == "skip")
    acknowledged_keys = sorted(
        entry.key for entry in entries_for_spec
        if entry.kind == "skip" and "acknowledged" in entry.tags
    )
    unacknowledged_keys = sorted(
        entry.key for entry in entries_for_spec
        if entry.kind == "skip" and "acknowledged" not in entry.tags
    )
    return {
        "partial_coverage": bool(all_skipped_keys),
        "manifest_entry_count": len(entries_for_spec),
        "selected_entry_count": len(selected),
        "skipped_entry_count": len(all_skipped_keys),
        "skipped_keys": all_skipped_keys,
        "acknowledged_skip_count": len(acknowledged_keys),
        "unacknowledged_skip_count": len(unacknowledged_keys),
        "unacknowledged_keys": unacknowledged_keys,
    }


def _verify_implementation(
    config: ToolkitConfig,
    spec_name: str,
    scope: str,
    type_name: str | None,
    baseline: Path | None,
    git_ref: str | None,
    *,
    spec_payload: dict[str, Any] | None = None,
    diff: dict[str, Any] | None = None,
) -> tuple[int, dict[str, Any]]:
    if scope == "changed":
        if diff is None or spec_payload is None:
            old_spec, new_spec = _load_old_new_payloads(config, spec_name, baseline=baseline, git_ref=git_ref)
            if diff is None:
                diff = _compare_openapi(old_spec, new_spec) if config.manifest.surface == "openapi" else _compare_websocket(old_spec, new_spec)
            if spec_payload is None:
                spec_payload = new_spec
    else:
        if spec_payload is None:
            spec_payload = _load_spec_payload(config.canonical_spec_path(spec_name))
        diff = None

    selected, selection_issues = _select_entries(config, spec_name, scope, type_name, diff)
    issues = list(selection_issues)
    entries_for_spec = _entries_for_spec(config, spec_name)
    coverage_summary = _implementation_coverage_summary(entries_for_spec, selected)
    skip_evidence, skip_issues = evidence.alternative_checks(
        config, spec_name, spec_payload, entries_for_spec if scope == "all" else selected, scope == "all",
    )
    if scope == "all" and config.manifest.surface == "openapi":
        coverage_summary["schema_inventory"] = _schema_inventory(spec_payload, entries_for_spec)
    coverage_summary.update(skip_evidence)
    issues.extend(skip_issues)
    if scope == "all" and coverage_summary["unacknowledged_skip_count"]:
        issues.append(
            _type_issue(
                "warning",
                "implementation",
                f"Strict implementation verification is partial because {coverage_summary['unacknowledged_skip_count']} manifest entries are marked as kind='skip' (unacknowledged); {coverage_summary['acknowledged_skip_count']} additional skips are acknowledged",
            )
        )
    if config.manifest.surface == "openapi":
        schema_names = set(spec_payload.get("components", {}).get("schemas", {}))
    else:
        schema_names = {name for group in _extract_ws_types(spec_payload).values() for name in group}
    field_evidence, field_issues = evidence.field_checks(
        config, spec_name, entries_for_spec if scope == "all" else selected, scope == "all", schema_names,
    )
    issues.extend(field_issues)
    value_codecs, branch_issues = branches.verify(config, spec_name, spec_payload, selected, scope == "all")
    issues.extend(branch_issues)
    parents = _sealed_parents_to_verify(selected, entries_for_spec)
    parent_references = _sealed_parent_reference_map(entries_for_spec)
    by_parent: dict[str, list[ManifestEntry]] = defaultdict(list)
    parent_keys = {parent.key for parent in parents}
    for entry in entries_for_spec:
        if not entry.parent:
            continue
        parent = parent_references.get(entry.parent)
        if parent and parent.key in parent_keys and entry.key != parent.key:
            by_parent[parent.key].append(entry)

    needs_enum_records = scope == "all" or any(entry.kind == "enum" for entry in selected)
    schema_records = _extract_openapi_schemas(spec_payload) if config.manifest.surface == "openapi" and needs_enum_records else None
    class_index = _dart_class_index(config) if scope == "all" and config.manifest.surface == "openapi" else {}
    declaration_cache: dict[tuple[Path, str], Any] = {}
    enum_discovery: dict[str, Any] = {}
    model_issues = []
    for entry in selected:
        if entry.kind == "skip":
            # Skip entries bypass full verification but still run type checks
            # when they have a schema and Dart file (fields are real code).
            if entry.schema:
                issues.extend(_verify_field_types(config, spec_payload, entry))
            continue
        if entry.key in value_codecs:
            continue
        if entry.kind == "enum":
            model_issues.extend(_verify_enum_entry(config, spec_payload, entry, schema_records=schema_records, class_index=class_index, declaration_cache=declaration_cache))
        elif entry.kind == "sealed_parent":
            continue
        elif entry.kind == "extension" and not entry.schema:
            issues.extend(_verify_extension_entry(config, entry))
        else:
            if entry.kind not in {"object", "sealed_variant", "extension"}:
                issues.append(_type_issue(
                    "info",
                    entry.key,
                    f"Unrecognized manifest entry kind '{entry.kind}' for {entry.key}; treating as object",
                    file=entry.file,
                ))
            model_issues.extend(_verify_object_entry(config, spec_payload, entry))

    remaining, reviewed = reviews.classify(config, spec_name, spec_payload, selected, scope == "all", model_issues)
    issues.extend(remaining)

    # Run type checks on skip entries that weren't in the selected set.
    # _select_entries with scope="all" excludes skip entries, but their
    # fields are real code and type mismatches should still be flagged.
    # Only do this for scope="all" — scoped runs should not surface
    # warnings from unrelated skip entries the caller didn't ask for.
    if scope == "all":
        selected_keys = {entry.key for entry in selected}
        for entry in entries_for_spec:
            if entry.kind == "skip" and entry.key not in selected_keys and entry.schema:
                issues.extend(_verify_field_types(config, spec_payload, entry))

    if scope == "all" and config.manifest.surface == "openapi":
        inferred, inference_issues, enum_discovery = _discover_untracked_string_enums(config, spec_name, spec_payload, class_index)
        issues.extend(contracts.verify(config, spec_name, spec_payload, coverage_summary, enum_discovery))
        issues.extend(inference_issues)
        for entry in inferred:
            issues.extend(_verify_enum_entry(config, spec_payload, entry, schema_records=schema_records, class_index=class_index, declaration_cache=declaration_cache, require_fallback=False))

    for parent in parents:
        issues.extend(_verify_sealed_parent(config, parent, by_parent.get(parent.key, [])))
        issues.extend(_verify_sealed_parent_variant_coverage(parent, spec_payload, by_parent.get(parent.key, []), all_types=config.manifest.types))

    coverage_gaps = []
    operation_evidence = {}
    endpoint_action_mismatches: list[dict[str, Any]] = []
    if config.manifest.surface == "openapi" and scope in {"changed", "all"}:
        resource_filter = _changed_openapi_resources(diff) if scope == "changed" else None
        coverage_gaps, operation_evidence = _coverage_gaps(config, spec_payload, spec_name, resource_filter=resource_filter)
        for gap in coverage_gaps:
            issues.append(_type_issue("error", gap["resource"], gap["reason"]))
        endpoint_action_mismatches = _endpoint_action_issues(config, spec_payload, resource_filter=resource_filter)
        issues.extend(endpoint_action_mismatches)

    active = {entry.key for entry in selected} | parent_keys
    issues, advisories = reviews.advisories(
        config, spec_name, spec_payload, "implementation", active, scope == "all", issues,
        {key: [entry.key for entry in children] for key, children in by_parent.items()},
    )
    exit_code = EXIT_FAILURE if any(issue["level"] == "error" for issue in issues) else EXIT_SUCCESS

    payload = {
        "command": "verify",
        "check": "implementation",
        **({"reviewed_advisories": advisories} if advisories else {}),
        "scope": scope,
        "selected_types": [entry.key for entry in selected],
        **({"reviewed_diagnostics": reviewed} if reviewed else {}),
        "enum_discovery": enum_discovery,
        "value_codecs": value_codecs,
        "field_evidence": field_evidence,
        "operation_evidence": operation_evidence,
        "coverage_gaps": coverage_gaps,
        "endpoint_action_mismatches": endpoint_action_mismatches,
        "coverage_summary": coverage_summary,
        "issues": issues,
        "summary": {
            **({"reviewed": len(reviewed)} if reviewed else {}),
            **({"reviewed_advisories": len(advisories)} if advisories else {}),
            "errors": sum(1 for issue in issues if issue["level"] == "error"),
            "warnings": sum(1 for issue in issues if issue["level"] == "warning"),
            "infos": sum(1 for issue in issues if issue["level"] == "info"),
        },
    }
    return exit_code, payload


def _verify_sibling_consistency(
    config: ToolkitConfig,
    selected: list[ManifestEntry],
    entries_for_spec: list[ManifestEntry],
    participants: dict[str, list[str]] | None = None,
) -> tuple[list[dict[str, Any]], list[str]]:
    issues: list[dict[str, Any]] = []

    parent_references = _sealed_parent_reference_map(entries_for_spec)
    relevant_parent_names: set[str] = set()
    for entry in selected:
        if entry.kind in ("sealed_variant", "skip") and entry.parent:
            relevant_parent_names.update(
                _parent_reference_names(entries_for_spec, entry.parent)
            )
        elif entry.kind in ("sealed_parent", "skip", "extension"):
            relevant_parent_names.update(
                _parent_reference_names(entries_for_spec, entry.key)
            )
            relevant_parent_names.update(
                _parent_reference_names(entries_for_spec, entry.dart_class)
            )

    if not relevant_parent_names:
        return issues, []

    by_parent: dict[str, list[ManifestEntry]] = defaultdict(list)
    for entry in entries_for_spec:
        if entry.kind in ("sealed_variant", "skip") and entry.parent:
            parent_names = _parent_reference_names(entries_for_spec, entry.parent)
            if parent_names & relevant_parent_names:
                canonical = parent_references.get(entry.parent)
                group_key = canonical.key if canonical else entry.parent
                by_parent[group_key].append(entry)

    compared_parents: list[str] = []
    for parent_key, siblings in by_parent.items():
        if participants is not None:
            participants[parent_key] = [entry.key for entry in siblings]
        if len(siblings) < 2:
            continue

        # Fields listed in the parent's excluded_properties are known to
        # diverge intentionally — skip them in sibling comparison.
        # Look up via manifest key first, then parent_references, then
        # search entries_for_spec by dart_class (handles skip-wrapper
        # parents like key "interactions:Content" / dart_class "InteractionContent").
        parent_entry = config.manifest.types.get(parent_key) or parent_references.get(parent_key)
        if not parent_entry:
            for candidate in entries_for_spec:
                if candidate.dart_class == parent_key or candidate.key == parent_key:
                    parent_entry = candidate
                    break
        parent_excluded = set(
            camel_case(p) for p in (parent_entry.excluded_properties if parent_entry else [])
        )

        sibling_fields: dict[str, dict[str, DartField]] = {}
        for entry in siblings:
            file_path = config.resolve_package_path(entry.file)
            if file_path.exists():
                sibling_fields[entry.key] = extract_fields(file_path, entry.dart_class)

        all_field_names: set[str] = set()
        for fields in sibling_fields.values():
            all_field_names.update(fields.keys())
        all_field_names -= parent_excluded

        had_overlap = False
        for field_name in sorted(all_field_names):
            appearances = {
                key: fields[field_name]
                for key, fields in sibling_fields.items()
                if field_name in fields
            }
            if len(appearances) < 2:
                continue
            had_overlap = True

            nullabilities = {f.is_nullable for f in appearances.values()}
            if len(nullabilities) > 1:
                nullable = sorted(k for k, f in appearances.items() if f.is_nullable)
                non_nullable = sorted(k for k, f in appearances.items() if not f.is_nullable)
                issues.append(_type_issue(
                    "warning", parent_key,
                    f"Field '{field_name}' has inconsistent nullability: "
                    f"nullable in [{', '.join(nullable)}], "
                    f"non-nullable in [{', '.join(non_nullable)}]",
                ))

            types = {f.dart_type for f in appearances.values()}
            if len(types) > 1:
                details = sorted(f"{k}={f.dart_type}" for k, f in appearances.items())
                issues.append(_type_issue(
                    "warning", parent_key,
                    f"Field '{field_name}' has inconsistent types: "
                    f"{', '.join(details)}",
                ))

        if had_overlap:
            compared_parents.append(parent_key)

    return issues, sorted(compared_parents)


def _verify_consistency(
    config: ToolkitConfig,
    spec_name: str,
    scope: str,
    type_name: str | None,
    baseline: Path | None,
    git_ref: str | None,
) -> tuple[int, dict[str, Any]]:
    if scope == "changed":
        old_spec, new_spec = _load_old_new_payloads(config, spec_name, baseline=baseline, git_ref=git_ref)
        diff = _compare_openapi(old_spec, new_spec) if config.manifest.surface == "openapi" else _compare_websocket(old_spec, new_spec)
    else:
        diff = None

    selected, selection_issues = _select_entries(config, spec_name, scope, type_name, diff)
    entries_for_spec = _entries_for_spec(config, spec_name)
    issues = list(selection_issues)

    participants: dict[str, list[str]] = {}
    sibling_issues, checked_parents = _verify_sibling_consistency(
        config, selected, entries_for_spec, participants,
    )
    advisories = []
    if evidence.settings(config, spec_name).get("reviewed_advisories"):
        spec = new_spec if scope == "changed" else _load_spec_payload(config.canonical_spec_path(spec_name))
        sibling_issues, advisories = reviews.advisories(
            config, spec_name, spec, "consistency", set(participants) | {e.key for e in selected},
            scope == "all", sibling_issues, participants,
        )
    issues.extend(sibling_issues)

    error_count = sum(1 for i in issues if i["level"] == "error")
    exit_code = EXIT_FAILURE if error_count else EXIT_SUCCESS

    return exit_code, {
        "command": "verify",
        "check": "consistency",
        "scope": scope,
        "selected_types": sorted(entry.key for entry in selected),
        "checked_parent_groups": checked_parents,
        "sibling_group_count": len(checked_parents),
        **({"reviewed_advisories": advisories} if advisories else {}),
        "issues": issues,
        "summary": {
            **({"reviewed_advisories": len(advisories)} if advisories else {}),
            "errors": error_count,
            "warnings": sum(1 for i in issues if i["level"] == "warning"),
            "infos": sum(1 for i in issues if i["level"] == "info"),
        },
    }


def _discover_barrel_files(config: ToolkitConfig) -> list[Path]:
    if config.package.barrel_files:
        return [config.resolve_package_path(path) for path in config.package.barrel_files]
    lib_dir = config.package_root / "lib"
    discovered = [path for path in sorted(lib_dir.glob("*.dart")) if not path.name.startswith("_")]
    if discovered:
        return discovered
    return [config.resolve_package_path(config.package.barrel_file)]


def _parse_exports(config: ToolkitConfig, path: Path, visited: set[Path]) -> set[Path]:
    path = path.resolve()
    if path in visited:
        return set()
    visited.add(path)
    code, literals = _dart_code_and_literals(read_text(path), mark_strings=True)
    exported: set[Path] = set()
    package = f"package:{config.package.name}/"
    values = dict(literals)
    for directive in re.finditer(r"\bexport\s*@[^;]*;", code):
        # URI literals may be adjacent. Ignore comparison strings inside
        # conditional export tests and include every possible target.
        for group in re.finditer(r"(?:\bexport|\))\s*((?:@\s*)+)", directive[0]):
            positions = (directive.start() + group.start(1) + m.start()
                         for m in re.finditer("@", group[1]))
            uri = unquote("".join(values.get(pos, "") for pos in positions))
            if not uri.endswith(".dart"):
                continue
            if uri.startswith(package):
                target = config.package_root / "lib" / uri[len(package):]
            elif ":" not in uri:
                target = path.parent / uri
            else:
                continue
            target = target.resolve()
            if target.is_relative_to(config.package_root) and target.is_file():
                exported.add(target)
                exported.update(_parse_exports(config, target, visited))
    return exported


def _internal_models(config, model_files, exported):
    """Internal helpers must stay outside the barrel and public manifest."""
    rules = config.package.internal_models
    if not isinstance(rules, dict):
        raise ToolkitError("internal_models must map model paths to declaration lists")
    bound = {config.resolve_package_path(e.file) for e in config.manifest.types.values() if e.file}
    checked, issues = [], []
    for file, names in rules.items():
        path = config.resolve_package_path(file)
        expected = set(evidence.names(names, file))
        if path not in model_files or file != path.relative_to(config.package_root).as_posix():
            problem = "Missing or ineligible internal model"
        elif path in exported or path in bound:
            problem = "Internal model exported or bound in public manifest"
        else:
            code, _ = _dart_code_and_literals(read_text(path))
            declarations = set(re.findall(
                r"\b(?:class|enum|mixin|typedef|extension(?:\s+type)?)\s+([A-Z]\w*)", code,
            ))
            if declarations == expected:
                checked.append(file)
                continue
            problem = f"Internal declaration inventory changed: {sorted(declarations)}"
        issues.append(_type_issue("error", file, problem, file=file))
    return checked, issues


def _verify_exports(config: ToolkitConfig) -> tuple[int, dict[str, Any]]:
    models_dir = config.package_root / (
        config.package.live_models_dir
        if config.manifest.surface == "websocket" and config.package.live_models_dir
        else config.package.models_dir
    )
    if not models_dir.exists():
        raise ToolkitError(f"Models directory not found: {models_dir}")
    model_files = []
    skip = set(config.package.skip_files) | set(config.package.internal_barrel_files)
    for path in models_dir.glob("**/*.dart"):
        if path.name in skip or any(part.startswith(".") for part in path.relative_to(models_dir).parts):
            continue
        head = "\n".join(read_text(path).splitlines()[:5])
        if PART_OF_RE.search(head):
            continue
        model_files.append(path.resolve())
    barrel_files = _discover_barrel_files(config)
    exported: set[Path] = set()
    visited: set[Path] = set()
    for barrel in barrel_files:
        exported.update(_parse_exports(config, barrel, visited))
    checked, issues = _internal_models(config, model_files, exported)
    internal = {config.resolve_package_path(file) for file in checked}
    missing = [str(path.relative_to(config.package_root)) for path in model_files if path not in exported and path not in internal]
    exit_code = EXIT_FAILURE if missing or issues else EXIT_SUCCESS
    return exit_code, {
        "command": "verify",
        "check": "exports",
        "barrel_files": [str(path.relative_to(config.package_root)) for path in barrel_files],
        "missing_exports": sorted(missing),
        "internal_models": checked,
        "issues": issues,
        "summary": {"missing_export_count": len(missing)},
    }


def _append_removed_api_issues(
    issues: list[dict[str, Any]],
    text: str,
    label: str,
    removed_apis: list[dict[str, Any]],
) -> None:
    for line_number, line in enumerate(text.splitlines(), 1):
        for removed in removed_apis:
            api_name = removed.get("api")
            if api_name and api_name in line:
                issues.append(_type_issue("error", api_name, f"Removed API still referenced in {label}:{line_number}"))


def _append_drift_pattern_issues(
    issues: list[dict[str, Any]],
    text: str,
    label: str,
    drift_patterns: list[dict[str, Any]],
    *,
    code_blocks_only: bool,
) -> None:
    if code_blocks_only:
        in_dart = False
        block_start = 0
        current_block: list[str] = []
        for line_number, line in enumerate(text.splitlines(), 1):
            if line.strip() == "```dart":
                in_dart = True
                block_start = line_number
                current_block = []
                continue
            if line.strip() == "```" and in_dart:
                block_text = "\n".join(current_block)
                for pattern_info in drift_patterns:
                    pattern = pattern_info.get("pattern")
                    if not pattern:
                        continue
                    for match in re.finditer(pattern, block_text):
                        issue_line = block_start + block_text[: match.start()].count("\n")
                        issues.append(
                            _type_issue(
                                pattern_info.get("severity", "warning"),
                                pattern,
                                f"{pattern_info.get('message', 'Documentation drift detected')} ({label}:{issue_line})",
                            )
                        )
                in_dart = False
                continue
            if in_dart:
                current_block.append(line)
        return

    for pattern_info in drift_patterns:
        pattern = pattern_info.get("pattern")
        if not pattern:
            continue
        for match in re.finditer(pattern, text):
            issue_line = 1 + text[: match.start()].count("\n")
            issues.append(
                _type_issue(
                    pattern_info.get("severity", "warning"),
                    pattern,
                    f"{pattern_info.get('message', 'Documentation drift detected')} ({label}:{issue_line})",
                )
            )


def _example_files(config: ToolkitConfig) -> dict[str, Path]:
    examples_dir = config.package_root / config.package.examples_dir
    if not examples_dir.exists():
        return {}
    return {
        _normalize_example_name(path.stem): path
        for path in examples_dir.glob("*_example.dart")
    }


def _verify_tool_properties(config: ToolkitConfig, readme: str) -> list[dict[str, Any]]:
    issues: list[dict[str, Any]] = []
    readme_lower = readme.lower()
    for property_name, details in sorted(config.documentation.tool_properties.items()):
        search_terms = [term.lower() for term in details.get("search_terms", []) if term]
        if not search_terms:
            search_terms = [property_name.lower()]
        if any(term in readme_lower for term in search_terms):
            continue
        description = details.get("description") or property_name
        issues.append(
            _type_issue(
                "error",
                property_name,
                f"README is missing tool documentation for {description}",
            )
        )
    return issues


_INFRASTRUCTURE_RESOURCES = {
    "base_resource", "resource_base", "streaming", "streaming_resource",
}

_DEPRECATED_RESOURCES = {
    "assistants", "threads", "runs", "messages", "vectorStores",
}


def _docs_coverage_summary(config: ToolkitConfig, readme: str = "") -> dict[str, Any]:
    discovered_resources = _discover_openapi_doc_resources(config)
    excluded_resources = sorted(set(config.documentation.excluded_resources))
    excluded_from_examples = sorted(set(config.documentation.excluded_from_examples))
    normalized_excluded_resources = {_normalize_resource_name(item) for item in excluded_resources}
    verified_resources = [
        resource for resource in discovered_resources if resource.resource_key not in normalized_excluded_resources
    ]
    # Only flag partial coverage when non-infrastructure resources are excluded.
    # Infrastructure resources (base classes, streaming helpers) are always
    # excluded and don't represent gaps in documentation coverage.
    # Deprecated resources (legacy APIs superseded by newer ones) are also
    # excluded from this check — they are intentionally undocumented.
    # Resources that are excluded from verification but whose name
    # appears in the README are considered documented (access-path mismatch)
    # and also don't represent gaps. Check multiple name variants.
    readme_lower = readme.lower()

    def _appears_in_readme(name: str) -> bool:
        if not readme_lower:
            return False
        # Try snake_case, bare name without _resource suffix, and space-separated form.
        # Use word-boundary matching to avoid false positives (e.g. "beta" matching
        # "ChatKit API (Beta)" when the actual beta resource is undocumented).
        base = name.replace("_resource", "").replace("-", "_").strip("_").lower()
        variants = {name.lower(), snake_case(name), base, base.replace("_", " ")}
        return any(
            re.search(rf"(?<!\()\b{re.escape(v)}\b(?!\))", readme_lower)
            for v in variants if v
        )

    non_infra_excluded = [
        r for r in excluded_resources
        if r not in _INFRASTRUCTURE_RESOURCES
        and r not in _DEPRECATED_RESOURCES
        and not _appears_in_readme(r)
    ]
    return {
        "partial_coverage": bool(non_infra_excluded or excluded_from_examples),
        "discovered_resource_count": len(discovered_resources),
        "verified_resource_count": len(verified_resources),
        "excluded_resources": excluded_resources,
        "excluded_from_examples": excluded_from_examples,
    }


def _verify_openapi_docs(config: ToolkitConfig, readme: str) -> list[dict[str, Any]]:
    issues = _verify_tool_properties(config, readme)
    discovered_resources = _discover_openapi_doc_resources(config)
    excluded_resources = {_normalize_resource_name(item) for item in config.documentation.excluded_resources}
    excluded_from_examples = {_normalize_resource_name(item) for item in config.documentation.excluded_from_examples}
    resource_to_example = {
        _normalize_resource_name(resource): _normalize_example_name(example)
        for resource, example in config.documentation.resource_to_example.items()
    }

    implemented_resources = [
        resource
        for resource in discovered_resources
        if resource.resource_key not in excluded_resources
    ]
    implemented_resource_keys = {resource.resource_key for resource in implemented_resources}
    implemented_access_paths = {
        resource.access_path.lower()
        for resource in implemented_resources
    }
    excluded_access_paths = {
        resource.access_path.lower()
        for resource in discovered_resources
        if resource.resource_key in excluded_resources
    }
    # Include raw exclusion names so non-API references (e.g. client.close())
    # are also suppressed in the README stale-reference check.
    excluded_access_paths |= {name.lower() for name in config.documentation.excluded_resources}
    # Auto-detect client utility methods (close, fromEnvironment, createLiveClient, etc.)
    # from *_client.dart files so README references to these methods don't get flagged
    # as stale resource references.
    client_methods = _dart_client_method_inventory(config)
    # _dart_client_method_inventory returns snake_case (e.g. "create_live_client").
    # Convert to camelCase then lowercase to match the README scanner's output.
    client_method_access_paths = {camel_case(m).lower() for m in client_methods}
    excluded_access_paths |= client_method_access_paths - implemented_access_paths
    readme_lower = readme.lower()

    def _resource_in_readme(resource: OpenApiDocResource) -> bool:
        # Primary: client.resourceName code reference
        if f"client.{resource.access_path.lower()}" in readme_lower:
            return True
        # Fallback: display-name variants (e.g. "auth tokens", "cached contents")
        # matching the resource key as it might appear in tables or prose.
        base = snake_case(resource.resource_key).replace("_resource", "").strip("_")
        variants = {resource.resource_key.lower(), base, base.replace("_", " ")}
        return any(
            re.search(rf"\b{re.escape(v)}\b", readme_lower)
            for v in variants if v
        )

    documented_resources = {
        resource.resource_key
        for resource in implemented_resources
        if _resource_in_readme(resource)
    }
    missing_resources = sorted(implemented_resource_keys - documented_resources)
    for resource in missing_resources:
        issues.append(_type_issue("error", resource, "Implemented resource is missing from README"))

    mentioned_resources: set[str] = set()
    known_access_paths = implemented_access_paths | excluded_access_paths
    for match in re.finditer(r"client\.([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)", readme_lower):
        segments = match.group(1).split(".")
        prefixes = [".".join(segments[: index + 1]) for index in range(len(segments))]
        matched_prefix = False
        for prefix in prefixes:
            if prefix in known_access_paths:
                mentioned_resources.add(prefix)
                matched_prefix = True
        if not matched_prefix and segments:
            mentioned_resources.add(segments[0])

    stale_resources = sorted(
        mentioned_resources - implemented_access_paths - excluded_access_paths
    )
    for resource in stale_resources:
        issues.append(_type_issue("warning", resource, "README references a resource that is not implemented"))

    example_files = set(_example_files(config))
    for resource in sorted(
        (
            resource
            for resource in implemented_resources
            if resource.resource_key not in excluded_from_examples
        ),
        key=lambda item: item.resource_key,
    ):
        mapped = resource_to_example.get(resource.resource_key, resource.example_key)
        if mapped not in example_files:
            issues.append(
                _type_issue(
                    "error",
                    resource.resource_key,
                    f"Missing example file for resource '{resource.resource_key}'",
                )
            )

    return issues


def _verify_websocket_docs(config: ToolkitConfig, readme: str) -> list[dict[str, Any]]:
    issues: list[dict[str, Any]] = []
    readme_lower = readme.lower()
    example_files = _example_files(config)
    live_example_name = config.documentation.resource_to_example.get("live", "live")
    live_example_path = example_files.get(live_example_name)
    live_example_text = read_text(live_example_path).lower() if live_example_path and live_example_path.exists() else ""

    for feature_name, details in sorted(config.documentation.live_features.items()):
        search_terms = [term.lower() for term in details.get("search_terms", []) if term]
        if not search_terms:
            search_terms = [feature_name.lower()]
        if not any(term in readme_lower for term in search_terms):
            issues.append(_type_issue("error", feature_name, "Live feature is missing from README"))
        if not live_example_text:
            issues.append(_type_issue("error", feature_name, f"Missing example file for feature '{feature_name}'"))
        elif not any(term in live_example_text for term in search_terms):
            issues.append(_type_issue("error", feature_name, "Live feature is missing from websocket example"))

    return issues


def _verify_docs(config: ToolkitConfig) -> tuple[int, dict[str, Any]]:
    issues: list[dict[str, Any]] = []
    readme_path = config.package_root / "README.md"
    if not readme_path.exists():
        raise ToolkitError(f"README.md not found in {config.package_root}")
    readme = read_text(readme_path)
    coverage_summary = _docs_coverage_summary(config, readme)
    if config.manifest.surface == "websocket":
        issues.extend(_verify_websocket_docs(config, readme))
    else:
        issues.extend(_verify_openapi_docs(config, readme))
    if coverage_summary["partial_coverage"]:
        issues.append(
            _type_issue(
                "warning",
                "documentation",
                "Documentation verification is partial because documentation.json excludes resources or example checks",
            )
        )

    _append_removed_api_issues(issues, readme, "README", config.documentation.removed_apis)
    _append_drift_pattern_issues(issues, readme, "README", config.documentation.drift_patterns, code_blocks_only=True)

    for example_name, example_path in sorted(_example_files(config).items()):
        text = read_text(example_path)
        label = str(example_path.relative_to(config.package_root))
        _append_removed_api_issues(issues, text, label, config.documentation.removed_apis)
        _append_drift_pattern_issues(issues, text, label, config.documentation.drift_patterns, code_blocks_only=False)

    exit_code = EXIT_FAILURE if any(issue["level"] == "error" for issue in issues) else EXIT_SUCCESS
    return exit_code, {
        "command": "verify",
        "check": "docs",
        "coverage_summary": coverage_summary,
        "issues": issues,
        "summary": {
            "errors": sum(1 for issue in issues if issue["level"] == "error"),
            "warnings": sum(1 for issue in issues if issue["level"] == "warning"),
            "infos": sum(1 for issue in issues if issue["level"] == "info"),
        },
    }


def _strip_fenced_code_blocks(markdown: str) -> str:
    stripped_lines: list[str] = []
    in_fence = False
    for line in markdown.splitlines():
        if README_FENCE_RE.match(line.strip()):
            in_fence = not in_fence
            stripped_lines.append("")
            continue
        stripped_lines.append("" if in_fence else line)
    return "\n".join(stripped_lines)


def _readme_headings(markdown: str) -> list[dict[str, Any]]:
    headings: list[dict[str, Any]] = []
    stripped = _strip_fenced_code_blocks(markdown)
    for line_number, line in enumerate(stripped.splitlines(), start=1):
        match = README_HEADING_RE.match(line)
        if not match:
            continue
        headings.append(
            {
                "level": len(match.group(1)),
                "title": match.group(2).strip(),
                "line": line_number,
            }
        )
    return headings


def _section_from_heading(markdown: str, headings: list[dict[str, Any]], title: str, level: int = 2) -> str:
    matching = [
        (index, heading)
        for index, heading in enumerate(headings)
        if heading["level"] == level and heading["title"] == title
    ]
    if not matching:
        return ""
    index, heading = matching[0]
    lines = markdown.splitlines()
    end_line = len(lines) + 1
    for next_heading in headings[index + 1 :]:
        if next_heading["level"] <= level:
            end_line = next_heading["line"]
            break
    return "\n".join(lines[heading["line"] - 1 : end_line - 1])


def _extract_opening_paragraph(markdown: str) -> str:
    lines = markdown.splitlines()
    saw_h1 = False
    paragraph: list[str] = []
    for line in lines:
        stripped = line.strip()
        if not saw_h1:
            if stripped.startswith("# "):
                saw_h1 = True
            continue
        if not stripped:
            if paragraph:
                break
            continue
        if stripped.startswith("[") or stripped.startswith("!["):
            if not paragraph:
                continue
        if stripped.startswith(">") or stripped.startswith("<details>"):
            if paragraph:
                break
            continue
        paragraph.append(stripped)
    return " ".join(paragraph)


def _section_has_code_block(section: str) -> bool:
    return bool(README_CODE_BLOCK_RE.search(section))


def _mask_readme_matches(pattern: str, markdown: str) -> str:
    return re.sub(pattern, lambda match: re.sub(r"[^\n]", " ", match.group()), markdown)


def _strip_readme_comments(markdown: str) -> str:
    return _mask_readme_matches(r"<!--[\s\S]*?-->", markdown)


def _strip_readme_code_spans(markdown: str) -> str:
    return _mask_readme_matches(r"(?<!`)(`+)(?!`)[\s\S]*?(?<!`)\1(?!`)", markdown)


def _readme_example_path(target: str, package_url: str | None) -> str | None:
    path = target.removeprefix("./")
    if package_url:
        path = path.removeprefix(f"{package_url}/")
    if not path.startswith("example/"):
        return None
    decoded_path = unquote(path)
    if "\\" in decoded_path or any(part in {".", ".."} for part in decoded_path.split("/")):
        return None
    return path


def _readme_example_links(section: str, package_url: str | None = None) -> list[str]:
    content = _strip_readme_code_spans(_strip_readme_comments(_strip_fenced_code_blocks(section)))
    return [
        path
        for match in README_EXAMPLE_LINK_RE.finditer(content)
        if (path := _readme_example_path(match.group(1), package_url)) is not None
    ]


class _ReadmeDetailsParser(HTMLParser):
    """Locate disclosures without treating examples or HTML comments as markup."""

    def __init__(self, markdown: str) -> None:
        super().__init__(convert_charrefs=True)
        self.markdown = markdown
        self.line_offsets = [0]
        for line in markdown.splitlines(keepends=True):
            self.line_offsets.append(self.line_offsets[-1] + len(line))
        self.blocks: list[dict[str, Any]] = []
        self.stack: list[dict[str, Any]] = []
        self.summary: dict[str, Any] | None = None
        self.unmatched_closings: list[int] = []

    def _offset(self) -> int:
        line, column = self.getpos()
        return self.line_offsets[line - 1] + column

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if tag == "details":
            if self.stack:
                self.stack[-1]["has_children"] = True
            block = {
                "start": self._offset(),
                "end": len(self.markdown),
                "title": "",
                "open": any(name == "open" for name, _ in attrs),
                "closed": False,
                "has_summary": False,
                "summary_closed": False,
                "has_children": False,
            }
            self.blocks.append(block)
            self.stack.append(block)
        elif tag == "summary" and self.stack:
            self.summary = self.stack[-1]
            self.summary["has_summary"] = True

    def handle_endtag(self, tag: str) -> None:
        if tag == "summary":
            if self.summary is not None:
                self.summary["summary_closed"] = True
            self.summary = None
        elif tag == "details":
            if not self.stack:
                self.unmatched_closings.append(self.getpos()[0])
                return
            block = self.stack.pop()
            block["end"] = self.markdown.index(">", self._offset()) + 1
            block["closed"] = True
            if self.summary is block:
                self.summary = None

    def handle_data(self, data: str) -> None:
        if self.summary is not None:
            self.summary["title"] += data


def _readme_usage_topics(
    section: str, package_url: str | None = None
) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Support summary topics, H3 groups, and the legacy H3 + disclosure layout."""
    parser = _ReadmeDetailsParser(section)
    parser.feed(_strip_readme_code_spans(_strip_fenced_code_blocks(section)))
    parser.close()
    issues: list[dict[str, Any]] = []
    topics: list[dict[str, Any]] = []
    offsets = parser.line_offsets
    headings = [
        heading for heading in _readme_headings(_strip_readme_comments(section))
        if heading["level"] == 3
        and not any(
            block["start"] <= offsets[heading["line"] - 1] < block["end"]
            for block in parser.blocks
        )
    ]

    for block in parser.blocks:
        title = re.sub(r"\s+", " ", block["title"]).strip()
        preceding = [h for h in headings if offsets[h["line"] - 1] < block["start"]]
        if not title or title.lower() == "show example":
            title = preceding[-1]["title"] if preceding else "Usage"
        for condition, message in (
            (not block["has_summary"] or not block["title"].strip(), "Usage disclosure should have a nonempty summary"),
            (block["has_summary"] and not block["summary_closed"], "Usage disclosure is missing its closing </summary> tag"),
            (not block["closed"], "Usage disclosure is missing its closing </details> tag"),
            (block["open"], "Usage disclosure should be collapsed by default (remove the open attribute)"),
        ):
            if condition:
                issues.append(_type_issue("warning", title, message, file="README.md"))
        if not block["has_children"]:
            topics.append({"title": title, "body": section[block["start"] : block["end"]]})

    for line in parser.unmatched_closings:
        issues.append(_type_issue("warning", "Usage", f"Unmatched </details> tag on Usage line {line}", file="README.md"))

    # Mask disclosures so category intros are not mistaken for topics, while
    # examples left expanded before/between/after disclosures are still checked.
    visible = list(_strip_readme_comments(section))
    for block in parser.blocks:
        for index in range(block["start"], block["end"]):
            if visible[index] != "\n":
                visible[index] = " "
    visible_text = "".join(visible)
    boundaries = [("Usage", 0)] + [(h["title"], offsets[h["line"] - 1]) for h in headings]
    for index, (title, start) in enumerate(boundaries):
        end = boundaries[index + 1][1] if index + 1 < len(boundaries) else len(section)
        body = visible_text[start:end]
        has_disclosure = any(start <= block["start"] < end for block in parser.blocks)
        if _section_has_code_block(body) or _readme_example_links(body, package_url) or (index > 0 and not has_disclosure):
            topics.append({"title": title, "body": body})
            issues.append(_type_issue("warning", title, "Usage topic should be collapsible inside <details>", file="README.md"))
    return topics, issues


def _readme_top_matter(markdown: str, headings: list[dict[str, Any]], *, before_h2_titles: tuple[str, ...]) -> str:
    lines = markdown.splitlines()
    end_line = len(lines) + 1
    title_set = set(before_h2_titles)
    for heading in headings:
        if heading["level"] == 2 and heading["title"] in title_set:
            end_line = heading["line"]
            break
    return "\n".join(lines[: end_line - 1])


def _is_readme_badge_line(line: str) -> bool:
    stripped = line.strip()
    return stripped.startswith("[![") or stripped.startswith("![")


def _readme_has_leading_llms_callout(
    markdown: str, llms_link_re: re.Pattern[str] = README_LLMS_LINK_RE
) -> bool:
    lines = markdown.splitlines()
    headings = _readme_headings(markdown)
    h1_line = next((heading["line"] for heading in headings if heading["level"] == 1), None)
    if h1_line is None:
        return False

    first_h2_line = next(
        (heading["line"] for heading in headings if heading["level"] == 2),
        len(lines),
    )

    index = h1_line
    while index < first_h2_line:
        stripped = lines[index].strip()
        if stripped == "> [!TIP]":
            block: list[str] = []
            while index < len(lines) and lines[index].lstrip().startswith(">"):
                block.append(lines[index])
                index += 1
            if llms_link_re.search("\n".join(block)) is not None:
                return True
            continue
        index += 1
    return False


def _verify_readme(config: ToolkitConfig) -> tuple[int, dict[str, Any]]:
    readme_path = config.package_root / "README.md"
    if not readme_path.exists():
        raise ToolkitError(f"README.md not found in {config.package_root}")

    readme = read_text(readme_path)
    headings = _readme_headings(readme)
    issues: list[dict[str, Any]] = []
    required_h2 = [
        "Features",
        "Why choose this client?",
        "Quickstart",
        "Configuration",
        "Usage",
        "Error Handling",
        "Examples",
        "API Coverage",
        "Official Documentation",
        "Sponsor",
        "License",
    ]

    for heading in headings:
        if README_EMOJI_RE.search(heading["title"]):
            issues.append(
                _type_issue(
                    "warning",
                    heading["title"],
                    f"Heading contains emoji on line {heading['line']}",
                    file="README.md",
                )
            )

    current_h2: str | None = None
    for heading in headings:
        if heading["level"] == 2:
            current_h2 = heading["title"]
        elif heading["level"] == 3 and current_h2 is None:
            issues.append(
                _type_issue(
                    "warning",
                    heading["title"],
                    f"H3 heading appears before any H2 on line {heading['line']}",
                    file="README.md",
                )
            )

    h2_positions: dict[str, int] = {}
    for heading in headings:
        if heading["level"] == 2 and heading["title"] not in h2_positions:
            h2_positions[heading["title"]] = heading["line"]

    for title in required_h2:
        if title not in h2_positions:
            issues.append(
                _type_issue(
                    "warning",
                    title,
                    "Required H2 section is missing",
                    file="README.md",
                )
            )

    if h2_positions.get("Quickstart", len(readme)) < h2_positions.get("Features", -1):
        required_h2.remove("Quickstart")
        required_h2.insert(0, "Quickstart")
    existing_positions = [h2_positions[title] for title in required_h2 if title in h2_positions]
    if existing_positions != sorted(existing_positions):
        issues.append(
            _type_issue(
                "warning",
                "section-order",
                "Required H2 sections are not in canonical order",
                file="README.md",
            )
        )

    opening_paragraph = _extract_opening_paragraph(readme)
    if "dart" not in opening_paragraph.lower():
        issues.append(
            _type_issue(
                "warning",
                "opening-paragraph",
                "Opening paragraph should mention Dart",
                file="README.md",
            )
        )
    if opening_paragraph.lower().startswith("unofficial"):
        issues.append(
            _type_issue(
                "warning",
                "opening-paragraph",
                "Opening paragraph should not start with 'Unofficial'",
                file="README.md",
            )
        )

    package_url = None
    if (repo_root := getattr(config, "repo_root", None)) is not None:
        try:
            package_url = _blob_url(repo_root, readme_path).removesuffix("/README.md")
        except ToolkitError:
            # Standalone package verification can still check relative links.
            pass
    llms_link_re = README_LLMS_LINK_RE
    if package_url:
        absolute_llms_url = re.escape(f"{package_url}/llms.txt")
        llms_link_re = re.compile(
            rf"\[llms\.txt\]\((?:\./llms\.txt|{absolute_llms_url})\)", re.IGNORECASE
        )
    top_matter = _readme_top_matter(readme, headings, before_h2_titles=(required_h2[0],))
    if not llms_link_re.search(top_matter):
        issues.append(
            _type_issue(
                "warning",
                "llms.txt",
                "README should link to ./llms.txt before the first required H2 section",
                file="README.md",
            )
        )
    elif not _readme_has_leading_llms_callout(readme, llms_link_re):
        issues.append(
            _type_issue(
                "warning",
                "llms.txt",
                "README should include a > [!TIP] callout linking to ./llms.txt in the top matter, before the first H2 section",
                file="README.md",
            )
        )

    quickstart_section = _section_from_heading(readme, headings, "Quickstart")
    if quickstart_section and not _section_has_code_block(quickstart_section):
        issues.append(
            _type_issue(
                "warning",
                "Quickstart",
                "Quickstart section should contain a code block",
                file="README.md",
            )
        )

    usage_topics, usage_issues = _readme_usage_topics(
        _section_from_heading(readme, headings, "Usage"), package_url
    )
    issues.extend(usage_issues)
    for topic in usage_topics:
        example_links = _readme_example_links(topic["body"], package_url)
        if not example_links:
            issues.append(
                _type_issue(
                    "warning",
                    topic["title"],
                    "Usage topic should link to an example file",
                    file="README.md",
                )
            )
        else:
            for example_link in example_links:
                if not (config.package_root / example_link).exists():
                    issues.append(
                        _type_issue(
                            "error",
                            topic["title"],
                            f"Usage topic links to missing example file '{example_link}'",
                            file="README.md",
                        )
                    )

    exit_code = EXIT_FAILURE if any(issue["level"] == "error" for issue in issues) else EXIT_SUCCESS
    return exit_code, {
        "command": "verify",
        "check": "readme",
        "issues": issues,
        "summary": {
            "errors": sum(1 for issue in issues if issue["level"] == "error"),
            "warnings": sum(1 for issue in issues if issue["level"] == "warning"),
            "headings": len(headings),
            "usage_subsections": len(usage_topics),
        },
    }


class _ReferenceUnavailableError(RuntimeError):
    pass


def _audit_issue(check: str, level: str, name: str, message: str, *, file: str | None = None) -> dict[str, Any]:
    issue = _type_issue(level, name, message, file=file)
    issue["check"] = check
    return issue


def _iter_schema_refs(node: Any) -> set[str]:
    refs: set[str] = set()
    if isinstance(node, dict):
        ref = node.get("$ref")
        if isinstance(ref, str):
            refs.add(_resolve_ref(ref))
        discriminator = node.get("discriminator", {})
        if isinstance(discriminator, dict):
            mapping = discriminator.get("mapping", {})
            if isinstance(mapping, dict):
                for target in mapping.values():
                    if isinstance(target, str):
                        refs.add(_resolve_ref(target))
        for value in node.values():
            refs.update(_iter_schema_refs(value))
    elif isinstance(node, list):
        for item in node:
            refs.update(_iter_schema_refs(item))
    return refs


def _iter_content_schema_refs(content: Any) -> set[str]:
    refs: set[str] = set()
    if not isinstance(content, dict):
        return refs
    for media in content.values():
        if not isinstance(media, dict):
            continue
        refs.update(_iter_schema_refs(media.get("schema")))
    return refs


def _iter_request_schema_refs(request_body: Any) -> set[str]:
    if not isinstance(request_body, dict):
        return set()
    return _iter_content_schema_refs(request_body.get("content", {}))


def _iter_response_schema_refs(responses: Any) -> set[str]:
    refs: set[str] = set()
    if not isinstance(responses, dict):
        return refs
    for status, response in responses.items():
        if not str(status).startswith("2") and status != "default":
            continue
        if not isinstance(response, dict):
            continue
        refs.update(_iter_content_schema_refs(response.get("content", {})))
    return refs


def _iter_parameter_schema_refs(
    parameters: Any,
    spec_payload: dict[str, Any],
    *,
    resolving_parameters: tuple[str, ...] = (),
) -> set[str]:
    refs: set[str] = set()
    if not isinstance(parameters, list):
        return refs
    component_parameters = spec_payload.get("components", {}).get("parameters", {})
    for parameter in parameters:
        if not isinstance(parameter, dict):
            continue
        ref = parameter.get("$ref")
        if isinstance(ref, str):
            if ref.startswith("#/components/parameters/"):
                parameter_name = _resolve_ref(ref)
                if parameter_name in resolving_parameters:
                    continue
                refs.update(
                    _iter_parameter_schema_refs(
                        [component_parameters.get(parameter_name)],
                        spec_payload,
                        resolving_parameters=(*resolving_parameters, parameter_name),
                    )
                )
                continue
            refs.update(_iter_schema_refs(parameter))
            continue
        refs.update(_iter_schema_refs(parameter.get("schema")))
        refs.update(_iter_content_schema_refs(parameter.get("content", {})))
    return refs


def _included_schema_names(
    config: ToolkitConfig,
    spec_name: str,
    spec_payload: dict[str, Any],
    *,
    include_excluded: bool,
) -> list[str]:
    spec = config.specs[spec_name]
    excluded_paths = config.manifest.coverage.get("excluded_paths", [])
    excluded_tags = set(config.manifest.coverage.get("excluded_tags", []))
    root_schemas: set[str] = set()
    for path, path_payload in spec_payload.get("paths", {}).items():
        if not isinstance(path_payload, dict):
            continue
        for method in HTTP_METHODS:
            operation = path_payload.get(method)
            if not isinstance(operation, dict):
                continue
            if not include_excluded:
                if any(_match_excluded_path(pattern, path) for pattern in excluded_paths):
                    continue
                if excluded_tags and any(tag in excluded_tags for tag in operation.get("tags", [])):
                    continue
            root_schemas.update(_iter_parameter_schema_refs(path_payload.get("parameters"), spec_payload))
            root_schemas.update(_iter_parameter_schema_refs(operation.get("parameters"), spec_payload))
            root_schemas.update(_iter_request_schema_refs(operation.get("requestBody")))
            root_schemas.update(_iter_response_schema_refs(operation.get("responses", {})))

    all_schemas = spec_payload.get("components", {}).get("schemas", {})
    pending = list(root_schemas)
    included: set[str] = set()
    while pending:
        current = pending.pop()
        if current in included or current not in all_schemas:
            continue
        included.add(current)
        pending.extend(sorted(_iter_schema_refs(all_schemas[current]) - included))

    excluded_schemas = set(spec.audit.excluded_schemas)
    return sorted(name for name in included if name not in excluded_schemas)


def _dart_models_root(config: ToolkitConfig) -> Path:
    return config.package_root / config.package.models_dir


def _dart_class_index(config: ToolkitConfig) -> dict[str, list[Path]]:
    models_dir = _dart_models_root(config)
    if not models_dir.exists():
        return {}
    skip_names = set(config.package.skip_files)
    index: dict[str, list[Path]] = defaultdict(list)
    for path in sorted(models_dir.rglob("*.dart")):
        if path.name in skip_names or any(part.startswith(".") for part in path.relative_to(models_dir).parts):
            continue
        for class_name in find_declared_classes(path):
            index[class_name].append(path)
    return {key: value for key, value in index.items()}


def _resolve_audit_class_matches(
    class_index: dict[str, list[Path]],
    class_name: str,
) -> list[tuple[str, Path]]:
    return [(class_name, path) for path in class_index.get(class_name, [])]


def _schema_manifest_match(config: ToolkitConfig, spec_name: str, schema_name: str) -> ManifestEntry | None:
    candidates = [entry for entry in _entries_for_spec(config, spec_name) if entry.schema_name == schema_name or entry.key == schema_name]
    if not candidates:
        return None
    exact_key = [entry for entry in candidates if entry.key == schema_name]
    if exact_key:
        return sorted(exact_key, key=lambda item: item.key)[0]
    exact_schema = [entry for entry in candidates if entry.schema_name == schema_name]
    if exact_schema:
        return sorted(exact_schema, key=lambda item: item.key)[0]
    return sorted(candidates, key=lambda item: item.key)[0]


def _resolve_schema_alias_match(
    config: ToolkitConfig,
    spec_name: str,
    alias_target: str,
    class_index: dict[str, list[Path]],
) -> tuple[str, ManifestEntry | None, str | None, Path | None, str | None]:
    manifest_matches = _lookup_entries(config, alias_target, spec_name)
    if len(manifest_matches) == 1:
        entry = manifest_matches[0]
        return "matched", entry, entry.dart_class, config.resolve_package_path(entry.file) if entry.file else None, "schema_alias"
    if len(manifest_matches) > 1:
        return "ambiguous", None, None, None, "schema_alias"
    class_matches = _resolve_audit_class_matches(class_index, alias_target)
    if len(class_matches) == 1:
        class_name, file_path = class_matches[0]
        return "matched", None, class_name, file_path, "schema_alias"
    if len(class_matches) > 1:
        return "ambiguous", None, None, None, "schema_alias"
    return "unmatched", None, None, None, None


def _heuristic_schema_match(
    schema_name: str,
    class_index: dict[str, list[Path]],
) -> tuple[str, str | None, Path | None, str | None]:
    candidates: list[tuple[str, str]] = [("exact_class", schema_name)]
    if schema_name.endswith("Object") and len(schema_name) > len("Object"):
        candidates.append(("strip_object_suffix", schema_name[: -len("Object")]))
    if schema_name.startswith("Create") and schema_name.endswith("Request") and len(schema_name) > len("CreateRequest"):
        candidates.append(("create_request_transform", schema_name[len("Create") :]))
    if schema_name.startswith("Create") and schema_name.endswith("Response") and len(schema_name) > len("CreateResponse"):
        candidates.append(("create_response_transform", schema_name[len("Create") :]))

    for source, class_name in candidates:
        matches = _resolve_audit_class_matches(class_index, class_name)
        if not matches:
            continue
        if len(matches) == 1:
            resolved_name, file_path = matches[0]
            return "matched", resolved_name, file_path, source
        return "ambiguous", None, None, source
    return "unmatched", None, None, None


def _schema_property_coverage(
    config: ToolkitConfig,
    file_path: Path,
    class_name: str,
    schema_name: str,
    spec_payload: dict[str, Any],
) -> dict[str, Any]:
    if not file_path.is_file():
        return {
            "covered_properties": [],
            "missing_properties": sorted(_openapi_property_info(spec_payload, schema_name)),
            "from_json_keys": [],
            "declared_fields": [],
        }

    content = read_text(file_path)
    class_block = extract_class_block(content, class_name)
    fields = extract_fields(file_path, class_name)
    constant_fields = _constant_getter_fields(class_block)
    inherited_fields = _inherited_member_fields(class_block)
    from_json_keys = extract_from_json_keys(content, class_name)
    properties = _openapi_property_info(spec_payload, schema_name)
    # A non-polymorphic tag is often written directly by the variant, with
    # dispatch handled by the enclosing factory rather than a stored field.
    tag = spec_payload["components"]["schemas"][schema_name].get("properties", {}).get("type", {})
    if ("type" in properties and "type" not in fields and "type" not in from_json_keys
            and evidence.emits_tag(content, class_name, tag)):
        constant_fields.add("type")
    covered: list[str] = []
    missing: list[str] = []
    for property_name in sorted(properties):
        field_name = camel_case(property_name)
        if (
            field_name in fields
            or property_name in fields
            or field_name in constant_fields
            or property_name in constant_fields
            or field_name in inherited_fields
            or property_name in inherited_fields
            or property_name in from_json_keys
        ):
            covered.append(property_name)
        else:
            missing.append(property_name)
    return {
        "covered_properties": covered,
        "missing_properties": missing,
        "from_json_keys": sorted(from_json_keys),
        "declared_fields": sorted(set(fields) | constant_fields | inherited_fields),
    }


def _normalize_audit_scope(scope: str, status: str) -> bool:
    if scope == "all":
        return True
    if scope == "matched":
        return status == "matched"
    return status != "matched"


def _python_module(path: Path) -> ast.Module:
    try:
        return ast.parse(path.read_text(), filename=str(path))
    except (OSError, UnicodeError, SyntaxError) as exc:
        raise ToolkitError(f"Failed to load Python module from path '{path}': {exc}") from exc


def _python_decorator_name(node: ast.AST) -> str | None:
    if isinstance(node, ast.Name):
        return node.id
    if isinstance(node, ast.Attribute):
        return node.attr
    if isinstance(node, ast.Call):
        return _python_decorator_name(node.func)
    return None


def _python_method_defs(node: ast.ClassDef) -> list[ast.FunctionDef | ast.AsyncFunctionDef]:
    return [
        item
        for item in node.body
        if isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef))
    ]


def _python_public_methods_from_class(node: ast.ClassDef) -> set[str]:
    methods: set[str] = set()
    for function in _python_method_defs(node):
        if function.name.startswith("_") or function.name == "__init__":
            continue
        decorator_names = {_python_decorator_name(decorator) for decorator in function.decorator_list}
        if decorator_names & {"property", "cached_property", "classmethod", "staticmethod"}:
            continue
        methods.add(function.name)
    return methods


def _python_top_level_classes(path: Path) -> dict[str, ast.ClassDef]:
    return {
        item.name: item
        for item in _python_module(path).body
        if isinstance(item, ast.ClassDef)
    }


def _python_class_index(root: Path) -> dict[str, list[Path]]:
    index: dict[str, list[Path]] = defaultdict(list)
    for path in sorted(root.rglob("*.py")):
        if any(part.startswith(".") for part in path.relative_to(root).parts):
            continue
        try:
            classes = _python_top_level_classes(path)
        except (SyntaxError, ToolkitError):
            continue
        for class_name in classes:
            index[class_name].append(path)
    return {key: value for key, value in index.items()}


def _python_name_from_expr(node: ast.AST | None) -> str | None:
    if node is None:
        return None
    if isinstance(node, ast.Name):
        return node.id
    if isinstance(node, ast.Attribute):
        return node.attr
    if isinstance(node, ast.Constant) and isinstance(node.value, str):
        return node.value
    if isinstance(node, ast.Subscript):
        return _python_name_from_expr(node.value)
    return None


def _python_property_members(node: ast.ClassDef) -> dict[str, str | None]:
    members: dict[str, str | None] = {}
    for function in _python_method_defs(node):
        decorator_names = {_python_decorator_name(decorator) for decorator in function.decorator_list}
        if function.name.startswith("_") or not (decorator_names & {"property", "cached_property"}):
            continue
        inferred = _python_name_from_expr(function.returns)
        if inferred is None:
            for child in ast.walk(function):
                if isinstance(child, ast.Return):
                    if isinstance(child.value, ast.Call):
                        inferred = _python_name_from_expr(child.value.func)
                        break
                    inferred = _python_name_from_expr(child.value)
                    if inferred:
                        break
        members[function.name] = inferred
    return members


def _python_init_members(node: ast.ClassDef) -> dict[str, str | None]:
    members: dict[str, str | None] = {}
    init_function = next((item for item in _python_method_defs(node) if item.name == "__init__"), None)
    if init_function is None:
        return members
    for child in ast.walk(init_function):
        if not isinstance(child, ast.Assign):
            continue
        for target in child.targets:
            if isinstance(target, ast.Attribute) and isinstance(target.value, ast.Name) and target.value.id == "self":
                class_name = _python_name_from_expr(child.value.func) if isinstance(child.value, ast.Call) else _python_name_from_expr(child.value)
                members[target.attr] = class_name
    return members


def _python_member_map(node: ast.ClassDef, member_map_name: str | None) -> dict[str, str | None]:
    if not member_map_name:
        return {}
    for item in node.body:
        if not isinstance(item, ast.Assign):
            continue
        for target in item.targets:
            if isinstance(target, ast.Name) and target.id == member_map_name and isinstance(item.value, ast.Dict):
                mapping: dict[str, str | None] = {}
                for key, value in zip(item.value.keys, item.value.values):
                    key_name = _python_name_from_expr(key)
                    value_name = _python_name_from_expr(value)
                    # Lazy client maps use (module path, class name). Keep the
                    # module so unrelated SDKs with the same class cannot win.
                    if isinstance(value, ast.Tuple) and len(value.elts) == 2 and all(
                        isinstance(part, ast.Constant) and isinstance(part.value, str)
                        and all(name.isidentifier() for name in part.value.split("."))
                        for part in value.elts
                    ):
                        value_name = ".".join(part.value for part in value.elts)
                    if key_name:
                        mapping[key_name] = value_name
                return mapping
    return {}


def _download_reference_repo(repo: str, ref: str, *, _max_attempts: int = 2) -> tuple[Path, Path]:
    url = f"https://codeload.github.com/{repo}/tar.gz/{ref}"
    request = Request(url, headers={"User-Agent": "api-toolkit/1.0"})
    temp_root = Path(tempfile.mkdtemp(prefix="api-toolkit-audit-"))
    archive_path = temp_root / "reference.tar.gz"
    for attempt in range(1, _max_attempts + 1):
        try:
            with urlopen(request, timeout=30) as response, archive_path.open("wb") as archive_file:
                shutil.copyfileobj(response, archive_file)
            with tarfile.open(archive_path, mode="r:gz") as tar:
                _extract_tar_safely(tar, temp_root)
            break
        except _ReferenceUnavailableError:
            shutil.rmtree(temp_root, ignore_errors=True)
            raise
        except (HTTPError, URLError, OSError, tarfile.TarError) as exc:
            if attempt < _max_attempts:
                # Clean up partial state before retrying to avoid stale files.
                for child in temp_root.iterdir():
                    if child.is_dir():
                        shutil.rmtree(child, ignore_errors=True)
                    else:
                        child.unlink(missing_ok=True)
                time.sleep(2)
                continue
            shutil.rmtree(temp_root, ignore_errors=True)
            raise _ReferenceUnavailableError(f"Failed to download reference implementation {repo}@{ref}: {exc}") from exc
        finally:
            archive_path.unlink(missing_ok=True)
    extracted = next((path for path in temp_root.iterdir() if path.is_dir()), temp_root)
    return extracted, temp_root


def _extract_tar_safely(tar: tarfile.TarFile, destination: Path) -> None:
    destination = destination.resolve()
    members = tar.getmembers()
    for member in members:
        member_path = (destination / member.name).resolve()
        try:
            member_path.relative_to(destination)
        except ValueError as exc:
            raise _ReferenceUnavailableError(
                f"Archive member '{member.name}' would extract outside '{destination}'"
            ) from exc
    if "filter" in inspect.signature(tar.extractall).parameters:
        tar.extractall(destination, filter="data")
    else:  # pragma: no cover - older Python fallback
        # Emulate filter="data" by excluding symlinks, hardlinks, and device files.
        safe_members = [
            m
            for m in members
            if not (m.issym() or m.islnk() or m.isdev())
        ]
        tar.extractall(destination, members=safe_members)


def _reference_symbol_path(root: Path, relative: str) -> Path:
    root_resolved = root.resolve()
    resolved = (root_resolved / relative).resolve()
    try:
        resolved.relative_to(root_resolved)
    except ValueError as exc:
        raise ToolkitError(
            f"Configured reference implementation path '{relative}' escapes "
            f"the reference root '{root_resolved}'"
        ) from exc
    return resolved


def _apply_symbol_filters(values: set[str], config: ReferenceSymbolConfig) -> set[str]:
    filtered = set(values)
    if config.include:
        filtered &= set(config.include)
    if config.exclude:
        filtered -= set(config.exclude)
    return filtered


def _apply_symbol_aliases(values: set[str], aliases: dict[str, str]) -> set[str]:
    return {aliases.get(value, value) for value in values}


def _normalize_reference_resource(name: str) -> str:
    return _normalize_coverage_resource_name(name)


def _normalize_reference_method(name: str) -> str:
    return snake_case(name)


def _reference_resource_name_from_path(base: Path, path: Path, aliases: dict[str, str]) -> str:
    relative_parts = list(path.relative_to(base).with_suffix("").parts)
    if base.name != "resources" and relative_parts and relative_parts[0] != base.name:
        relative_parts = [base.name, *relative_parts]
    collapsed_parts: list[str] = []
    for part in relative_parts:
        if collapsed_parts and collapsed_parts[-1] == part:
            continue
        collapsed_parts.append(part)
    raw_name = "_".join(collapsed_parts)
    alias_target = aliases.get(raw_name, aliases.get(path.stem, raw_name))
    return _normalize_reference_resource(alias_target)


def _reference_types_from_init_exports(root: Path, config: ReferenceSymbolConfig) -> set[str]:
    path = _reference_symbol_path(root, config.path or "")
    module = _python_module(path)
    exported = set()
    explicit_all: set[str] | None = None
    for node in module.body:
        if isinstance(node, ast.ImportFrom) and node.module != "__future__":
            for alias in node.names:
                if alias.name != "*" and not alias.name.startswith("_"):
                    exported.add(alias.asname or alias.name)
        elif isinstance(node, ast.Assign):
            for target in node.targets:
                if isinstance(target, ast.Name) and target.id == "__all__" and isinstance(node.value, (ast.List, ast.Tuple)):
                    explicit_all = {
                        item.value
                        for item in node.value.elts
                        if isinstance(item, ast.Constant) and isinstance(item.value, str)
                    }
    if explicit_all is not None:
        exported = (exported & explicit_all) if exported else explicit_all
    exported = _apply_symbol_filters(exported, config)
    return _apply_symbol_aliases(exported, config.aliases)


def _reference_types_from_single_file(root: Path, config: ReferenceSymbolConfig) -> set[str]:
    values: set[str] = set()
    for relative in config.all_paths:
        path = _reference_symbol_path(root, relative)
        values.update(name for name in _python_top_level_classes(path) if not name.startswith("_"))
    values = _apply_symbol_filters(values, config)
    return _apply_symbol_aliases(values, config.aliases)


def _reference_types_from_recursive_paths(root: Path, config: ReferenceSymbolConfig) -> set[str]:
    values: set[str] = set()
    for relative in config.all_paths:
        base = _reference_symbol_path(root, relative)
        for path in sorted(base.rglob("*.py")):
            if path.name == "__init__.py":
                continue
            values.update(name for name in _python_top_level_classes(path) if not name.startswith("_"))
    values = _apply_symbol_filters(values, config)
    return _apply_symbol_aliases(values, config.aliases)


def _python_methods_for_class(
    class_index: dict[str, list[Path]],
    class_name: str | None,
) -> tuple[set[str], str | None]:
    if not class_name:
        return set(), "Reference class could not be inferred"
    module, _, class_name = class_name.rpartition(".")
    paths = class_index.get(class_name, [])
    if module:
        suffix = tuple(module.split("."))
        paths = [path for path in paths if path.with_suffix("").parts[-len(suffix):] == suffix]
    if not paths:
        return set(), f"Reference class '{class_name}' was not found"
    if len(paths) > 1:
        return set(), f"Reference class '{class_name}' is ambiguous across multiple files"
    path = paths[0]
    node = _python_top_level_classes(path)[class_name]
    methods = _python_public_methods_from_class(node)
    # Generated wrapper classes can inherit the API from a sibling module.
    # Only follow direct, explicit local imports in the indexed source tree.
    bases = {base.id for base in node.bases if isinstance(base, ast.Name)}
    for statement in _python_module(path).body:
        if not isinstance(statement, ast.ImportFrom) or statement.level != 1 or not statement.module:
            continue
        source = path.parent.joinpath(*statement.module.split(".")).with_suffix(".py")
        for alias in statement.names:
            if (alias.asname or alias.name) in bases and source in class_index.get(alias.name, []):
                methods.update(_python_public_methods_from_class(_python_top_level_classes(source)[alias.name]))
    return {_normalize_reference_method(method) for method in methods}, None


def _reference_resources_from_stainless(
    root: Path,
    config: ReferenceSymbolConfig,
) -> tuple[dict[str, set[str]], list[dict[str, Any]]]:
    resources: dict[str, set[str]] = {}
    issues: list[dict[str, Any]] = []
    base = _reference_symbol_path(root, config.path or "")
    for path in sorted(base.rglob("*.py")):
        if path.name == "__init__.py" or path.name.startswith("_"):
            continue
        classes = _python_top_level_classes(path)
        resource_methods: set[str] = set()
        for class_name, node in classes.items():
            base_names = {_python_name_from_expr(base_node) for base_node in node.bases}
            if not (base_names & {"SyncAPIResource", "AsyncAPIResource", "SyncPage", "AsyncPage"}):
                continue
            resource_methods.update(_normalize_reference_method(method) for method in _python_public_methods_from_class(node))
        if not resource_methods:
            continue
        resource_name = _reference_resource_name_from_path(base, path, config.aliases)
        if config.include and resource_name not in {_normalize_reference_resource(item) for item in config.include}:
            continue
        if resource_name in {_normalize_reference_resource(item) for item in config.exclude}:
            continue
        resources.setdefault(resource_name, set()).update(resource_methods)
    return resources, issues


def _reference_resources_from_client_members(
    root: Path,
    config: ReferenceSymbolConfig,
    class_index: dict[str, list[Path]],
) -> tuple[dict[str, set[str]], list[dict[str, Any]]]:
    path = _reference_symbol_path(root, config.path or "")
    classes = _python_top_level_classes(path)
    if not config.class_name or config.class_name not in classes:
        raise ToolkitError(f"Reference client class '{config.class_name}' not found in {path}")
    client_class = classes[config.class_name]
    members = {}
    members.update(_python_property_members(client_class))
    members.update(_python_init_members(client_class))
    members.update(_python_member_map(client_class, config.member_map_name))
    issues: list[dict[str, Any]] = []
    resources: dict[str, set[str]] = {}
    allowed_include = {_normalize_reference_resource(item) for item in config.include}
    blocked = {_normalize_reference_resource(item) for item in config.exclude}
    for member_name, class_name in sorted(members.items()):
        resource_name = _normalize_reference_resource(config.aliases.get(member_name, member_name))
        if allowed_include and resource_name not in allowed_include:
            continue
        if resource_name in blocked or member_name.startswith("_"):
            continue
        methods, error = _python_methods_for_class(class_index, class_name)
        if error:
            issues.append(_audit_issue("reference", "warning", resource_name, error))
        resources.setdefault(resource_name, set()).update(methods)
    return resources, issues


def _reference_global_methods_from_client(
    root: Path,
    config: ReferenceSymbolConfig,
) -> tuple[set[str], list[dict[str, Any]]]:
    path = _reference_symbol_path(root, config.path or "")
    classes = _python_top_level_classes(path)
    if not config.class_name or config.class_name not in classes:
        raise ToolkitError(f"Reference client class '{config.class_name}' not found in {path}")
    methods = _python_public_methods_from_class(classes[config.class_name])
    normalized = {_normalize_reference_method(config.aliases.get(method, method)) for method in methods}
    normalized = _apply_symbol_filters(normalized, config)
    return normalized, []


def _load_reference_resources(
    root: Path,
    reference: ReferenceImplConfig,
    class_index: dict[str, list[Path]],
) -> tuple[str, dict[str, set[str]] | set[str], list[dict[str, Any]]]:
    if reference.resources is None:
        return "none", {}, []
    config = reference.resources
    if config.adapter == "python_stainless_resources":
        resources, issues = _reference_resources_from_stainless(root, config)
        return "grouped", resources, issues
    if config.adapter == "python_client_members":
        resources, issues = _reference_resources_from_client_members(root, config, class_index)
        return "grouped", resources, issues
    if config.adapter == "python_client_methods":
        methods, issues = _reference_global_methods_from_client(root, config)
        return "global", methods, issues
    raise ToolkitError(f"Unsupported reference resources adapter '{config.adapter}'")


def _load_reference_types(root: Path, reference: ReferenceImplConfig) -> set[str]:
    if reference.types is None:
        return set()
    config = reference.types
    if config.adapter == "python_init_exports":
        return _reference_types_from_init_exports(root, config)
    if config.adapter == "python_single_file_classes":
        return _reference_types_from_single_file(root, config)
    if config.adapter == "python_recursive_classes":
        return _reference_types_from_recursive_paths(root, config)
    raise ToolkitError(f"Unsupported reference types adapter '{config.adapter}'")


def _audit_dart_export_targets(path: Path) -> set[Path]:
    targets: set[Path] = set()
    for directive in DART_EXPORT_DIRECTIVE_RE.finditer(read_text(path)):
        for _, relative_path in DART_QUOTED_PATH_RE.findall(directive.group(0)):
            target = (path.parent / relative_path).resolve()
            if target.exists():
                targets.add(target)
    return targets


def _audit_dart_resource_sources(path: Path, visited: set[Path] | None = None) -> set[Path]:
    visited = visited or set()
    resolved_path = path.resolve()
    if resolved_path in visited or not resolved_path.exists():
        return set()
    visited.add(resolved_path)
    sources = {resolved_path}
    for target in _audit_dart_export_targets(resolved_path):
        sources.update(_audit_dart_resource_sources(target, visited))
    return sources


def _dart_resource_class_details(
    class_name: str,
    class_sources: dict[str, set[Path]],
) -> tuple[set[str], list[tuple[str, str]]]:
    methods: set[str] = set()
    child_resources: set[tuple[str, str]] = set()
    for source_path in sorted(class_sources.get(class_name, set())):
        content = read_text(source_path)
        class_block = extract_class_block(content, class_name)
        if not class_block:
            continue
        methods.update(
            _normalize_reference_method(method)
            for method in extract_public_methods(source_path, class_name)
        )
        child_resources.update(
            (getter_name, child_class)
            for child_class, getter_name in DART_RESOURCE_GETTER_RE.findall(class_block)
        )
    return methods, sorted(child_resources)


def _dart_resource_inventory(config: ToolkitConfig) -> tuple[dict[str, set[str]], set[str]]:
    resources_dir = config.package_root / config.package.resources_dir
    resources: dict[str, set[str]] = {}
    global_methods: set[str] = set()
    if not resources_dir.exists():
        return resources, global_methods
    class_sources: dict[str, set[Path]] = defaultdict(set)
    root_resources: list[tuple[str, str]] = []
    for path in sorted(resources_dir.rglob("*_resource.dart")):
        resource_name = _normalize_reference_resource(path.stem)
        class_name = to_pascal_case(path.stem)
        root_resources.append((resource_name, class_name))
        for source_path in sorted(_audit_dart_resource_sources(path)):
            for declared_class in find_declared_classes(source_path):
                if declared_class.endswith("Resource"):
                    class_sources[declared_class].add(source_path)

    class_details = {
        class_name: _dart_resource_class_details(class_name, class_sources)
        for class_name in sorted(class_sources)
    }
    referenced_children = {
        child_class
        for _, children in class_details.values()
        for _, child_class in children
        if child_class in class_details
    }

    visited: set[tuple[str, str]] = set()
    for resource_name, class_name in root_resources:
        if class_name in referenced_children:
            continue
        pending = [(resource_name, class_name)]
        while pending:
            current_name, current_class = pending.pop()
            if (current_name, current_class) in visited or current_class not in class_details:
                continue
            visited.add((current_name, current_class))
            methods, child_resources = class_details[current_class]
            resources.setdefault(current_name, set()).update(methods)
            global_methods.update(methods)
            for getter_name, child_class in child_resources:
                if child_class not in class_details:
                    continue
                child_name = f"{current_name}_{_normalize_reference_resource(getter_name)}"
                pending.append((child_name, child_class))
    return resources, global_methods


def _dart_client_method_inventory(config: ToolkitConfig) -> set[str]:
    src_dir = config.package_root / "lib" / "src"
    if not src_dir.exists():
        return set()
    methods: set[str] = set()
    for path in sorted(src_dir.rglob("*_client.dart")):
        for class_name in find_declared_classes(path):
            if not class_name.endswith("Client"):
                continue
            methods.update(
                _normalize_reference_method(method)
                for method in extract_public_methods(path, class_name)
            )
            methods.update(
                _normalize_reference_method(factory)
                for factory in extract_named_factories(path, class_name)
            )
    return methods


def _load_optional_spec_payload(config: ToolkitConfig, spec_name: str) -> dict[str, Any] | None:
    try:
        spec_path = _selected_spec_path(config, spec_name, prefer_fetched=True)
    except ToolkitError:
        return None
    return _load_spec_payload(spec_path)


def _audit_schema_selector_candidates(config: ToolkitConfig, schema_filter: str) -> dict[str, set[str]]:
    candidates: dict[str, set[str]] = defaultdict(set)
    for entry in config.manifest.types.values():
        if entry.key == schema_filter or entry.schema_name == schema_filter or entry.dart_class == schema_filter:
            candidates[entry.spec].add(entry.key)
    for spec_name in config.specs:
        spec_payload = _load_optional_spec_payload(config, spec_name)
        if spec_payload is None:
            continue
        if schema_filter in spec_payload.get("components", {}).get("schemas", {}):
            candidates[spec_name].add(schema_filter)
    return dict(candidates)


def _format_audit_schema_selector_candidates(candidates: dict[str, set[str]]) -> str:
    return ", ".join(
        f"{spec_name}: {', '.join(sorted(values))}"
        for spec_name, values in sorted(candidates.items())
    )


def _resolve_audit_spec_name(
    config: ToolkitConfig,
    requested_spec_name: str | None,
    *,
    checks: list[str],
    schema_filter: str | None,
) -> str:
    if requested_spec_name:
        return config.get_spec(requested_spec_name)[0]
    if "schema" not in checks or not schema_filter:
        return config.get_spec(None)[0]
    candidates = _audit_schema_selector_candidates(config, schema_filter)
    if not candidates:
        raise ToolkitError(f"Unknown schema '{schema_filter}'")
    if len(candidates) > 1:
        raise ToolkitError(
            f"Schema selector '{schema_filter}' is ambiguous across specs. "
            f"Use --spec-name. Candidates: {_format_audit_schema_selector_candidates(candidates)}"
        )
    return next(iter(candidates))


def _resolve_audit_schema_filter(
    config: ToolkitConfig,
    spec_name: str,
    schema_filter: str | None,
    spec_payload: dict[str, Any],
) -> str | None:
    if not schema_filter:
        return None
    matches = _lookup_entries(config, schema_filter, spec_name)
    if len(matches) == 1:
        return matches[0].schema_name
    if len(matches) > 1:
        candidates = ", ".join(sorted(entry.key for entry in matches))
        raise ToolkitError(
            f"Schema selector '{schema_filter}' is ambiguous in spec '{spec_name}'. Candidates: {candidates}"
        )
    available_schemas = set(spec_payload.get("components", {}).get("schemas", {}))
    if schema_filter in available_schemas:
        return schema_filter
    raise ToolkitError(f"Unknown schema '{schema_filter}'")


def _run_schema_audit(
    config: ToolkitConfig,
    spec_name: str,
    spec_payload: dict[str, Any],
    *,
    scope: str,
    schema_filter: str | None,
    include_excluded: bool,
) -> dict[str, Any]:
    audit = config.specs[spec_name].audit
    class_index = _dart_class_index(config)
    included = _included_schema_names(config, spec_name, spec_payload, include_excluded=include_excluded)
    available_schemas = set(spec_payload.get("components", {}).get("schemas", {}))
    resolved_schema_filter = _resolve_audit_schema_filter(config, spec_name, schema_filter, spec_payload)
    if resolved_schema_filter and resolved_schema_filter not in included and resolved_schema_filter in available_schemas:
        included.append(resolved_schema_filter)
        included = sorted(set(included))

    issues: list[dict[str, Any]] = []
    schema_items: list[dict[str, Any]] = []
    compared = {}
    for schema_name in included:
        if resolved_schema_filter and schema_name != resolved_schema_filter:
            continue

        manifest_entry = _schema_manifest_match(config, spec_name, schema_name)
        status = "unmatched"
        source = None
        class_name = None
        file_path: Path | None = None
        manifest_key = None

        if manifest_entry is not None:
            status = "matched"
            source = "manifest"
            class_name = manifest_entry.dart_class
            file_path = config.resolve_package_path(manifest_entry.file) if manifest_entry.file else None
            manifest_key = manifest_entry.key
        elif schema_name in audit.schema_aliases:
            status, alias_entry, class_name, file_path, source = _resolve_schema_alias_match(
                config, spec_name, audit.schema_aliases[schema_name], class_index
            )
            if alias_entry is not None:
                manifest_key = alias_entry.key
                class_name = alias_entry.dart_class
                file_path = config.resolve_package_path(alias_entry.file) if alias_entry.file else None
        else:
            status, class_name, file_path, source = _heuristic_schema_match(schema_name, class_index)

        kind = config.manifest.types[manifest_key].kind if manifest_key else None
        if status == "matched" and not (file_path and file_path.is_file() and class_name):
            status = "unmatched"
        item = {
            "schema_name": schema_name,
            "manifest_kind": kind,
            "status": status,
            "source": source,
            "manifest_key": manifest_key,
            "dart_class": class_name,
            "file": str(file_path.relative_to(config.package_root)) if file_path and file_path.exists() else (str(file_path) if file_path else None),
            "covered_properties": [],
            "missing_properties": [],
        }
        if status == "matched" and class_name and file_path is not None:
            coverage = _schema_property_coverage(config, file_path, class_name, schema_name, spec_payload)
            item.update(coverage)
            if coverage["missing_properties"]:
                issues.append(
                    _audit_issue(
                        "schema",
                        "warning",
                        schema_name,
                        f"Matched Dart model is missing properties: {', '.join(coverage['missing_properties'])}",
                        file=item["file"],
                    )
                )
        elif status == "ambiguous":
            issues.append(_audit_issue("schema", "warning", schema_name, f"Schema match is ambiguous after applying '{source}'"))
        else:
            issues.append(_audit_issue("schema", "warning", schema_name, "Schema has no Dart model match"))

        compared[schema_name] = item
        if _normalize_audit_scope(scope, status):
            schema_items.append(item)

    matched_count = sum(1 for item in schema_items if item["status"] == "matched")
    ambiguous_count = sum(1 for item in schema_items if item["status"] == "ambiguous")
    unmatched_count = sum(1 for item in schema_items if item["status"] == "unmatched")
    result = {
        "status": "ok",
        "scope": scope,
        "schema_filter": resolved_schema_filter,
        "included_schema_count": len(included),
        "returned_schema_count": len(schema_items),
        "matched_schema_count": matched_count,
        "ambiguous_schema_count": ambiguous_count,
        "unmatched_schema_count": unmatched_count,
        "schemas": schema_items,
        "issues": issues,
    }
    audit_reviews.schema(config, spec_name, spec_payload, result, compared,
                         include_excluded and not resolved_schema_filter)
    return result


def _run_reference_audit(config: ToolkitConfig, spec_name: str) -> dict[str, Any]:
    reference = config.specs[spec_name].audit.reference_impl
    if reference is None:
        raise ToolkitError(f"Spec '{spec_name}' has no audit.reference_impl configuration")

    try:
        repo_root, temp_root = _download_reference_repo(reference.repo, reference.ref)
    except _ReferenceUnavailableError as exc:
        issue = _audit_issue("reference", "warning", "reference_impl", str(exc))
        return {
            "status": "unavailable",
            "repo": reference.repo,
            "ref": reference.ref,
            "issues": [issue],
        }

    try:
        python_index = _python_class_index(repo_root)
        mode, reference_resources, issues = _load_reference_resources(repo_root, reference, python_index)
        reference_types = _load_reference_types(repo_root, reference)
        dart_resources, _ = _dart_resource_inventory(config)
        dart_client_methods = _dart_client_method_inventory(config)
        dart_types = set(_dart_class_index(config))

        comparison_start = len(issues)
        method_evidence = {}
        missing_resources: list[str] = []
        missing_methods: list[dict[str, Any]] = []
        if mode == "grouped":
            grouped = reference_resources if isinstance(reference_resources, dict) else {}
            for resource_name, methods in sorted(grouped.items()):
                if resource_name not in dart_resources:
                    missing_resources.append(resource_name)
                    missing_methods.append({"resource": resource_name, "methods": sorted(methods)})
                    issues.append(_audit_issue("reference", "warning", resource_name, "Reference resource has no Dart counterpart"))
                    continue
                gaps = sorted(methods - dart_resources[resource_name])
                if gaps:
                    missing_methods.append({"resource": resource_name, "methods": gaps})
                    issues.append(
                        _audit_issue(
                            "reference",
                            "warning",
                            resource_name,
                            f"Dart resource is missing reference methods: {', '.join(gaps)}",
                        )
                    )
        elif mode == "global":
            global_methods = reference_resources if isinstance(reference_resources, set) else set()
            method_evidence, gaps = evidence.global_checks(config, spec_name, global_methods, dart_client_methods)
            for stale in method_evidence["stale"]:
                issues.append(_audit_issue("reference", "warning", stale, "Stale global method mapping"))
            if gaps:
                missing_methods.append({"resource": "*", "methods": gaps})
                issues.append(
                    _audit_issue(
                        "reference",
                        "warning",
                        "global_methods",
                        f"Dart client is missing reference methods: {', '.join(gaps)}",
                    )
                )

        missing_types = sorted(reference_types - dart_types)
        if missing_types:
            issues.append(
                _audit_issue(
                    "reference",
                    "warning",
                    "types",
                    f"Dart models are missing reference types: {', '.join(missing_types)}",
                )
            )

        result = {
            "status": "ok",
            "repo": reference.repo,
            "ref": reference.ref,
            "mode": mode,
            "reference_resource_count": len(reference_resources) if isinstance(reference_resources, dict) else 0,
            "reference_method_count": (len(reference_resources) if isinstance(reference_resources, set)
                                       else sum(map(len, reference_resources.values()))),
            "method_evidence": method_evidence,
            "missing_method_count": sum(len(item["methods"]) for item in missing_methods),
            "warning_count": sum(item["level"] == "warning" for item in issues),
            "reference_type_count": len(reference_types),
            "dart_resource_count": len(dart_resources),
            "dart_type_count": len(dart_types),
            "missing_resources": missing_resources,
            "missing_methods": missing_methods,
            "missing_types": missing_types,
            "issues": issues,
        }
        audit_reviews.reference(config, spec_name, result, reference_resources, reference_types,
                                issues[comparison_start:])
        return result
    finally:
        shutil.rmtree(temp_root, ignore_errors=True)


def command_audit(args: Any) -> tuple[int, dict[str, Any]]:
    config = load_toolkit_config(args.config_dir)
    if config.manifest.surface != "openapi":
        raise ToolkitError("The audit command currently supports OpenAPI skills only")

    checks = ["schema", "reference"] if args.checks == "all" else [args.checks]
    spec_name = _resolve_audit_spec_name(config, args.spec_name, checks=checks, schema_filter=args.schema)
    spec_payload = (
        _load_spec_payload(_selected_spec_path(config, spec_name, prefer_fetched=True))
        if "schema" in checks
        else None
    )
    results: dict[str, Any] = {}
    issues: list[dict[str, Any]] = []

    for check in checks:
        if check == "schema":
            if spec_payload is None:
                raise ToolkitError(f"No spec found for '{spec_name}'")
            result = _run_schema_audit(
                config,
                spec_name,
                spec_payload,
                scope=args.scope,
                schema_filter=args.schema,
                include_excluded=args.include_excluded,
            )
        elif check == "reference":
            result = _run_reference_audit(config, spec_name)
        else:  # pragma: no cover - argparse prevents this
            raise ToolkitError(f"Unsupported audit check '{check}'")
        results[check] = result
        issues.extend(result.get("issues", []))

    failed = any(issue["level"] == "error" for issue in issues)
    if evidence.settings(config, spec_name).get("reviewed_audits"):
        failed |= any(result.get("status") == "unavailable" for result in results.values())
    return EXIT_FAILURE if failed else EXIT_SUCCESS, {
        "command": "audit",
        "surface": config.manifest.surface,
        "spec_name": spec_name,
        "checks": checks,
        "results": results,
        "issues": issues,
        "summary": {
            "error_count": sum(1 for issue in issues if issue["level"] == "error"),
            "reviewed_count": sum(len(r.get("reviewed_issues", [])) for r in results.values()),
            "warning_count": sum(1 for issue in issues if issue["level"] == "warning"),
            "info_count": sum(1 for issue in issues if issue["level"] == "info"),
            "checks_with_findings": [name for name, result in results.items() if result.get("issues")],
            "unavailable_checks": [name for name, result in results.items() if result.get("status") == "unavailable"],
        },
    }
def _emit_review_changelog(config: ToolkitConfig, diff: dict[str, Any]) -> str:
    lines = [f"# {config.package.changelog_title}", ""]
    if config.manifest.surface == "openapi":
        summary = [
            ("New endpoints", len(diff["endpoints"]["added"])),
            ("Modified endpoints", len(diff["endpoints"]["modified"])),
            ("Removed endpoints", len(diff["endpoints"]["removed"])),
            ("New schemas", len(diff["schemas"]["added"])),
            ("Modified schemas", len(diff["schemas"]["modified"])),
            ("Removed schemas", len(diff["schemas"]["removed"])),
        ]
        lines.append("## Summary")
        lines.append("")
        for label, count in summary:
            lines.append(f"- {label}: {count}")
        lines.append("")
    else:
        lines.append("## Summary")
        lines.append("")
        for group in ("client_messages", "server_messages", "config_types", "enums"):
            lines.append(
                f"- {group}: +{len(diff[group]['added'])} / ~{len(diff[group]['modified'])} / -{len(diff[group]['removed'])}"
            )
        lines.append("")
    return "\n".join(lines)


def _emit_review_plan(config: ToolkitConfig, actions: list[str], issues: list[dict[str, Any]]) -> str:
    lines = [f"# {config.package.changelog_title} Implementation Plan", "", "## Prioritized Actions", ""]
    for action in actions:
        lines.append(f"- [ ] {action}")
    if issues:
        lines.extend(["", "## Review Issues", ""])
        for issue in issues:
            lines.append(f"- [{issue['level']}] {issue['name']}: {issue['message']}")
    return "\n".join(lines)


def _scaffold_enum_fallback_member(seen: set[str]) -> str:
    if "unknown" not in seen:
        candidate = "unknown"
    elif "unspecified" not in seen:
        candidate = "unspecified"
    else:
        candidate = "unknownValue"
    while candidate in seen:
        candidate = f"{candidate}Value"
    return candidate


def _has_scaffoldable_enum_values(values: list[Any]) -> bool:
    return any(isinstance(value, str) for value in values) and all(
        value is None or isinstance(value, str) for value in values
    )


def _dart_enum_member_name(value: str) -> str:
    identifier = re.sub(r"[^A-Za-z0-9_]+", "_", value)
    member = snake_case(identifier).replace("_", " ").title().replace(" ", "")
    member = member[:1].lower() + member[1:] if member else "value"
    if member[0].isdigit():
        member = f"value{member}"
    if member in _DART_RESERVED_ENUM_MEMBERS:
        member = f"{member}Value"
    return member


def _dart_enum_string_literal(value: str) -> str:
    escaped = json.dumps(value, ensure_ascii=False)[1:-1]
    # Dart supports escapes for complete Unicode code points, including non-BMP values.
    escaped = re.sub(r"[^\x20-\x7e]", lambda match: f"\\u{{{ord(match.group()):X}}}", escaped)
    escaped = escaped.replace("'", r"\'").replace("$", r"\$")
    return f"'{escaped}'"


def _scaffold_enum_source(class_name: str, values: list[Any]) -> str:
    if not _has_scaffoldable_enum_values(values):
        raise ToolkitError(f"Dart enum scaffold for '{class_name}' requires string values, optionally with null")
    nullable = None in values
    unique_members: list[tuple[str, str]] = []
    seen = set()
    for raw in values:
        if raw is None:
            continue
        member = _dart_enum_member_name(raw)
        while member in seen:
            member = f"{member}Value"
        seen.add(member)
        unique_members.append((member, raw))
    fallback_member = _scaffold_enum_fallback_member(seen)
    lines = [f"enum {class_name} {{"]
    for member, _ in unique_members:
        lines.append(f"  {member},")
    lines.append(f"  {fallback_member},")
    lines.append("}")
    lines.append("")
    nullable_suffix = "?" if nullable else ""
    lines.append(f"{class_name}{nullable_suffix} {camel_case(class_name)}FromString(String? value) {{")
    lines.append("  return switch (value) {")
    if nullable:
        lines.append("    null => null,")
    for member, raw in unique_members:
        lines.append(f"    {_dart_enum_string_literal(raw)} => {class_name}.{member},")
    lines.append(f"    _ => {class_name}.{fallback_member},")
    lines.append("  };")
    lines.append("}")
    lines.append("")
    lines.append(f"String{nullable_suffix} {camel_case(class_name)}ToString({class_name}{nullable_suffix} value) {{")
    lines.append("  return switch (value) {")
    if nullable:
        lines.append("    null => null,")
    for member, raw in unique_members:
        lines.append(f"    {class_name}.{member} => {_dart_enum_string_literal(raw)},")
    lines.append(f"    {class_name}.{fallback_member} => 'unknown',")
    lines.append("  };")
    lines.append("}")
    return "\n".join(lines) + "\n"


def _dart_type_from_prop(type_mappings: dict[str, str], prop: dict[str, Any]) -> str:
    if prop.get("ref"):
        return prop["ref"]
    # OpenAPI 3.1 allows type to be a list; normalize to a scalar (None for multi-type unions).
    type_name = _resolve_openapi31_type(prop.get("type"))
    if type_name == "array":
        items = prop.get("items", {})
        if isinstance(items, str):
            items = {"type": items} if items in _OPENAPI_BUILTIN_TYPES else {"$ref": items}
        if "$ref" in items:
            return f"List<{_resolve_ref(items['$ref'])}>"
        item_type = _resolve_openapi31_type(items.get("type", "dynamic")) or "dynamic"
        return f"List<{type_mappings.get(item_type, 'dynamic')}>"
    if type_name == "object":
        return "Map<String, dynamic>"
    return type_mappings.get(type_name, type_name or "dynamic")


def _is_scaffold_nonnull(prop: dict[str, Any]) -> bool:
    """Return True iff scaffold should generate a non-nullable Dart field/expression.

    A field is non-nullable only when it is required (must be present) AND not nullable
    (value cannot be null). A required-but-nullable field (e.g. anyOf: [T, null] in required)
    must still generate nullable Dart types and null-guards in fromJson.
    """
    return bool(prop.get("required")) and not bool(prop.get("nullable", False))


def _scaffold_array_from_json(field_name: str, prop: dict[str, Any], type_mappings: dict[str, str]) -> str:
    items = prop.get("items") or {}
    if isinstance(items, str):
        items = {"type": items} if items in _OPENAPI_BUILTIN_TYPES else {"$ref": items}
    value = f"json['{field_name}']"
    if "$ref" in items:
        ref_type = _resolve_ref(items["$ref"])
        expression = (
            f"({value} as List<dynamic>).map((item) => "
            f"{ref_type}.fromJson(item as Map<String, dynamic>)).toList()"
        )
    else:
        item_type = _resolve_openapi31_type(items.get("type"))
        if not item_type:
            return "TODO()"
        if item_type == "number":
            expression = f"({value} as List<dynamic>).map((item) => (item as num).toDouble()).toList()"
        else:
            dart_item_type = type_mappings.get(item_type, item_type or "dynamic")
            if dart_item_type == "dynamic":
                expression = f"({value} as List<dynamic>).toList()"
            else:
                expression = f"({value} as List<dynamic>).map((item) => item as {dart_item_type}).toList()"
    if _is_scaffold_nonnull(prop):
        return expression
    return f"{value} != null ? {expression} : null"


def _scaffold_from_json_expression(field_name: str, prop: dict[str, Any], type_mappings: dict[str, str]) -> str:
    dart_type = _dart_type_from_prop(type_mappings, prop)
    value = f"json['{field_name}']"
    if _resolve_openapi31_type(prop.get("type")) == "array":
        return _scaffold_array_from_json(field_name, prop, type_mappings)
    if prop.get("ref"):
        if _is_scaffold_nonnull(prop):
            return f"{dart_type}.fromJson({value} as Map<String, dynamic>)"
        return f"{value} != null ? {dart_type}.fromJson({value} as Map<String, dynamic>) : null"
    if dart_type == "double":
        if _is_scaffold_nonnull(prop):
            return f"({value} as num).toDouble()"
        return f"{value} != null ? ({value} as num).toDouble() : null"
    suffix = "" if _is_scaffold_nonnull(prop) else "?"
    return f"{value} as {dart_type}{suffix}"


def _scaffold_to_json_expression(field_name: str, prop: dict[str, Any], type_mappings: dict[str, str]) -> str:
    field = camel_case(field_name)
    nonnull = _is_scaffold_nonnull(prop)
    # Use null-aware operator only when required+nullable: the field is non-None in the
    # spec sense (must be present) but its value can be null. Plain optional fields
    # (required=False) are post-processed by _scaffold_nullable_to_json_expression.
    null_aware = not nonnull and bool(prop.get("required"))
    if _resolve_openapi31_type(prop.get("type")) == "array":
        items = prop.get("items") or {}
        if isinstance(items, str):
            items = {"type": items} if items in _OPENAPI_BUILTIN_TYPES else {"$ref": items}
        if "$ref" in items:
            dot = "?." if null_aware else "."
            return f"{field}{dot}map((item) => item.toJson()).toList()"
        if items.get("type"):
            return field
        return "TODO()"
    if prop.get("ref"):
        dot = "?." if null_aware else "."
        return f"{field}{dot}toJson()"
    return field


def _scaffold_nullable_to_json_expression(field_name: str, json_value: str) -> str:
    field = camel_case(field_name)
    if json_value == "TODO()":
        return json_value
    if json_value == field:
        return f"{field}!"
    prefix = f"{field}."
    if json_value.startswith(prefix):
        return f"{field}!{json_value[len(field):]}"
    return json_value


def _scaffold_class_source(class_name: str, props: dict[str, dict[str, Any]], type_mappings: dict[str, str], is_open: bool = False) -> str:
    lines = [
        "const Object _unsetCopyWithValue = _UnsetCopyWithSentinel();",
        "",
        "class _UnsetCopyWithSentinel {",
        "  const _UnsetCopyWithSentinel();",
        "}",
        "",
        f"class {class_name} {{",
    ]
    for name, prop in props.items():
        dart_type = _dart_type_from_prop(type_mappings, prop)
        suffix = "" if _is_scaffold_nonnull(prop) else "?"
        lines.append(f"  final {dart_type}{suffix} {camel_case(name)};")
    if is_open:
        lines.append("  final Map<String, dynamic>? extra;")
    lines.append("")
    lines.append(f"  const {class_name}({{")
    for name, prop in props.items():
        qualifier = "required " if prop.get("required") else ""
        lines.append(f"    {qualifier}this.{camel_case(name)},")
    if is_open:
        lines.append("    this.extra,")
    lines.append("  });")
    lines.append("")
    lines.append(f"  factory {class_name}.fromJson(Map<String, dynamic> json) {{")
    if is_open:
        known_keys = ", ".join(f"'{n}'" for n in props)
        lines.append(f"    final _knownKeys = <String>{{{known_keys}}};")
        lines.append("    final _extraEntries = { for (final e in json.entries) if (!_knownKeys.contains(e.key)) e.key: e.value };")
    lines.append(f"    return {class_name}(")
    for name, prop in props.items():
        field = camel_case(name)
        lines.append(f"      {field}: {_scaffold_from_json_expression(name, prop, type_mappings)},")
    if is_open:
        lines.append("      extra: _extraEntries.isEmpty ? null : _extraEntries,")
    lines.append("    );")
    lines.append("  }")
    lines.append("")
    lines.append("  Map<String, dynamic> toJson() => {")
    if is_open:
        lines.append("    if (extra != null) ...extra!,")
    for name, prop in props.items():
        field = camel_case(name)
        json_value = _scaffold_to_json_expression(name, prop, type_mappings)
        if prop.get("required"):
            lines.append(f"    '{name}': {json_value},")
        else:
            nullable_value = _scaffold_nullable_to_json_expression(name, json_value)
            if json_value == field:
                # Dart 3.7+ null-aware map entry: ?field is equivalent to
                # if (field != null) 'name': field  — cleaner for simple fields.
                lines.append(f"    '{name}': ?{field},")
            else:
                lines.append(f"    if ({field} != null) '{name}': {nullable_value},")
    lines.append("  };")
    lines.append("")
    lines.append(f"  {class_name} copyWith({{")
    for name, prop in props.items():
        lines.append(f"    Object? {camel_case(name)} = _unsetCopyWithValue,")
    if is_open:
        lines.append("    Object? extra = _unsetCopyWithValue,")
    lines.append("  }) {")
    lines.append(f"    return {class_name}(")
    for name, prop in props.items():
        field = camel_case(name)
        dart_type = _dart_type_from_prop(type_mappings, prop)
        if _is_scaffold_nonnull(prop):
            lines.append(
                f"      {field}: {field} == _unsetCopyWithValue ? this.{field} : {field}! as {dart_type},"
            )
        else:
            lines.append(
                f"      {field}: {field} == _unsetCopyWithValue ? this.{field} : {field} as {dart_type}?,"
            )
    if is_open:
        lines.append("      extra: extra == _unsetCopyWithValue ? this.extra : extra as Map<String, dynamic>?,")
    lines.append("    );")
    lines.append("  }")
    lines.append("")
    lines.append("  @override")
    lines.append("  String toString() =>")
    toString_parts = [f"{camel_case(name)}: ${camel_case(name)}" for name in props]
    if is_open:
        toString_parts.append("extra: $extra")
    lines.append(f"      '{class_name}(" + ", ".join(toString_parts) + ")';")
    lines.append("}")
    return "\n".join(lines) + "\n"


def _render_scaffold(config: ToolkitConfig, target: str, spec_name: str, name: str) -> tuple[str, str]:
    spec_payload = _load_spec_payload(_selected_spec_path(config, spec_name, prefer_fetched=True))
    entry = None
    try:
        entry = _resolve_entry(config, name, spec_name)
    except ToolkitError:
        entry = None
    schema_name = entry.schema_name if entry else name
    if config.manifest.surface == "openapi":
        schemas = spec_payload.get("components", {}).get("schemas", {})
        schema = schemas.get(schema_name)
        if target == "enum":
            values = list(_flatten_schema(schema or {}, schemas)["enum_values"].values())
            if not values:
                raise ToolkitError(f"Schema '{schema_name}' is not an enum")
            class_name = entry.dart_class if entry else to_pascal_case(schema_name)
            return _scaffold_enum_source(class_name, values), class_name
        if target == "schema":
            if not schema:
                raise ToolkitError(f"Unknown schema '{schema_name}'")
            props = _openapi_property_info(spec_payload, schema_name)
            raw_schema = spec_payload.get("components", {}).get("schemas", {}).get(schema_name, {})
            additional_props = raw_schema.get("additionalProperties")
            is_open = additional_props is True or isinstance(additional_props, dict)
            class_name = entry.dart_class if entry else ManifestEntry(schema_name, spec_name, "object", schema_name, "").dart_class
            return _scaffold_class_source(class_name, props, config.manifest.type_mappings, is_open=is_open), class_name
    else:
        if target == "enum":
            enum_values = spec_payload.get("enums", {}).get(schema_name, {}).get("values")
            if not enum_values:
                raise ToolkitError(f"Unknown websocket enum '{schema_name}'")
            class_name = entry.dart_class if entry else schema_name
            return _scaffold_enum_source(class_name, list(enum_values)), class_name
        if target in {"message", "config"}:
            if target == "message":
                raw = spec_payload.get("message_types", {}).get("client", {}).get(schema_name) or spec_payload.get("message_types", {}).get("server", {}).get(schema_name)
            else:
                raw = spec_payload.get("config_types", {}).get(schema_name)
            if not raw:
                raise ToolkitError(f"Unknown websocket {target} '{schema_name}'")
            props = {field_name: {**field_spec, "required": field_spec.get("required", False)} for field_name, field_spec in raw.get("fields", {}).items()}
            class_name = entry.dart_class if entry else schema_name
            return _scaffold_class_source(class_name, props, config.manifest.type_mappings), class_name
    raise ToolkitError(f"Unsupported scaffold target '{target}' for surface '{config.manifest.surface}'")


def _render_barrel(config: ToolkitConfig, name: str) -> str:
    relative = Path(name)
    if relative.suffix != ".dart":
        relative = relative / f"{relative.name}.dart"
    target_dir = config.package_root / relative.parent
    if not target_dir.exists():
        raise ToolkitError(f"Target directory does not exist for barrel scaffold: {target_dir}")
    exports = []
    for file_path in sorted(target_dir.glob("*.dart")):
        if file_path.name == relative.name or file_path.name.startswith("_"):
            continue
        exports.append(f"export '{file_path.name}';")
    return "\n".join(exports) + ("\n" if exports else "")


def _workspace_pubspec_update(pubspec: Path, package_path: str) -> str:
    content = pubspec.read_text()
    workspace_match = WORKSPACE_BLOCK_RE.search(content)
    if not workspace_match:
        raise ToolkitError("Workspace list not found in root pubspec.yaml")
    entries = [line.strip()[2:] for line in workspace_match.group(1).splitlines() if line.strip().startswith("- ")]
    if package_path not in entries:
        entries.append(package_path)
    entries = sorted(entries)
    replacement = "workspace:\n" + "".join(f"  - {entry}\n" for entry in entries)
    return content[: workspace_match.start()] + replacement + content[workspace_match.end() :]


def _default_skill_yaml(skill_name: str, product_display_name: str, surface_label: str) -> str:
    display_name = f"{product_display_name} {surface_label}"
    return (
        "interface:\n"
        f'  display_name: "{display_name}"\n'
        f'  short_description: "Manage {display_name} workflow"\n'
        f'  default_prompt: "Use ${skill_name} to review API changes, scaffold updates, and verify the client package."\n'
    )


def _render_skill_markdown(package_name: str, display_name: str, shortname: str, auth_env_vars: list[str], spec_names: list[str], refs: list[str], surface: str = "openapi") -> str:
    auth_line = ", ".join(f"`{value}`" for value in auth_env_vars) if auth_env_vars else "No auth env vars required"
    spec_table = "\n".join(f"| `{spec_name}` | Canonical {surface} spec |" for spec_name in spec_names)
    ref_lines = "\n".join(f"- [{ref}]({ref})" for ref in refs)
    return f"""---
name: {surface}-{shortname}
description: Update {package_name} from {display_name} {surface} changes. Use for full SDK alignment, spec refresh, change review, scaffolding, and verification.
---

# {display_name} {surface.title()} Workflow

## Prerequisites

- Auth: {auth_line}
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md). Use the commands below
at the corresponding stages of the shared workflow.

1. Fetch:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py fetch \\
  --config-dir packages/{package_name}/.agents/skills/{surface}-{shortname}/config
```
Fetch writes the candidate spec to the configured `output_dir` as `latest-<spec>.json`.
2. Review:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review \\
  --config-dir packages/{package_name}/.agents/skills/{surface}-{shortname}/config
```
3. Follow package references and use `scaffold` where suitable. Promote the reviewed candidate from `output_dir/latest-<spec>.json` into `packages/{package_name}/specs/` before final verification.
4. Verify:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify \\
  --config-dir packages/{package_name}/.agents/skills/{surface}-{shortname}/config \\
  --checks all --scope all
```

## Provider sources and candidate preparation

Complete before onboarding: link the public contract, release notes and
official SDKs. Specify revision pins, normalization, audit adapters and
any provider-specific exceptions to the default fetch steps above.

## Specs

| Spec | Description |
| --- | --- |
{spec_table}

## Package References

{ref_lines}
"""


def _render_review_checklist() -> str:
    return """# Review Checklist

Use the [package skill](../SKILL.md) for candidate preparation and verification.
Read and apply the [core review checklist](../../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md).
"""


def _render_package_guide(package_name: str, shortname: str) -> str:
    config_dir = f"packages/{package_name}/.agents/skills/openapi-{shortname}/config"
    return f"""# {package_name} OpenAPI Package Guide

## Core Paths

- Package root: `packages/{package_name}`
- Skill config: `{config_dir}`
- Canonical specs: `packages/{package_name}/specs/`

## Toolkit Commands

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py describe --config-dir {config_dir}
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py scaffold --config-dir {config_dir} --target schema --name ExampleSchema --dry-run
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir {config_dir} --checks exports --scope all
```

Run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.
"""


def _render_impl_patterns(package_name: str) -> str:
    return f"""# Implementation Patterns

- Extend the shared core patterns in [implementation-patterns-core.md](../../../../../../.agents/shared/api-toolkit/references/implementation-patterns-core.md).
## Provider contracts

Complete before onboarding: document operation variants, authentication,
transport framing, supported platforms and wire fixtures for this client.

- Keep model serialization manual and deterministic.
- Keep package-specific naming and layering consistent with `packages/{package_name}/lib/src/`.
"""


def _render_core_impl_patterns() -> str:
    return """# Core Implementation Patterns

- Prefer low-freedom workflows: fetch, review, scaffold, verify.
- Keep specs checked in under package `specs/`.
- Keep model serialization handwritten and predictable.
- Use null-omitting `toJson` and explicit `fromJson` parsing.
"""


def _render_core_review_checklist() -> str:
    return """# Core Review Checklist

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py fetch --config-dir <config-dir>
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review --config-dir <config-dir>
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir <config-dir> --checks all --scope all
```
"""


def _write_file(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content)


def _creation_plan(package_name: str, display_name: str, shortname: str, manifest: dict[str, Any]) -> str:
    schema_names = [key for key, entry in manifest["types"].items() if entry["kind"] != "skip"]
    enums = [key for key, entry in manifest["types"].items() if entry["kind"] == "enum"]
    objects = [key for key, entry in manifest["types"].items() if entry["kind"] != "enum"]
    lines = [
        f"# {display_name} Creation Plan",
        "",
        f"- Package: `{package_name}`",
        f"- Total tracked types: {len(schema_names)}",
        f"- Enums: {len(enums)}",
        f"- Objects/parents: {len(objects)}",
        "",
        "## First Steps",
        "",
        "- Run `review` after the first fetch to confirm the baseline is stable.",
        "- Use `scaffold --target enum` for enums before object models.",
        "- Fill in resources after core models are in place.",
        "- Promote the reviewed candidate from `output_dir/latest-main.json` into `specs/openapi.json` before final verification.",
        "- Run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.",
        "",
        "## Suggested Scaffold Commands",
        "",
    ]
    for name in schema_names[:10]:
        entry = manifest["types"][name]
        target = "enum" if entry["kind"] == "enum" else "schema"
        lines.append(
            f"- `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py scaffold --config-dir packages/{package_name}/.agents/skills/openapi-{shortname}/config --spec-name main --target {target} --name {name} --dry-run`"
        )
    return "\n".join(lines) + "\n"


def _load_shared_readme_template() -> str:
    template_path = Path(__file__).resolve().parents[2] / "readme-template.md"
    if not template_path.exists():
        raise ToolkitError(f"Shared README template not found at {template_path}")
    return template_path.read_text()


def _readme_api_url(spec_url: str | None) -> str | None:
    return spec_url if spec_url else None


def _render_example_scaffold(package_name: str) -> str:
    return (
        "Future<void> main() async {\n"
        f"  print('Replace this placeholder with a {package_name} example.');\n"
        "}\n"
    )


def _render_readme_scaffold(
    repo_root: Path,
    *,
    package_name: str,
    display_name: str,
    version: str,
    api_url: str | None,
) -> str:
    del repo_root  # Shared template is sourced from the toolkit checkout.
    # Ensure the shared template is present without coupling scaffolding to its headings.
    _load_shared_readme_template()

    api_identity = f"**[{display_name}]({api_url})**" if api_url else f"**{display_name}**"

    return (
        f"# {display_name} Dart Client\n\n"
        f"[![{package_name}](https://img.shields.io/pub/v/{package_name}.svg)](https://pub.dev/packages/{package_name})\n"
        f"[![MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)\n\n"
        f"{PACKAGE_LLMS_CALLOUT}\n"
        f"Dart client for the {api_identity} API. "
        "Works with Dart and Flutter on iOS, Android, macOS, Windows, Linux, Web, and server-side Dart.\n\n"
        "<details>\n"
        "<summary><b>Table of Contents</b></summary>\n\n"
        "- [Features](#features)\n"
        "- [Why choose this client?](#why-choose-this-client)\n"
        "- [Quickstart](#quickstart)\n"
        "- [Configuration](#configuration)\n"
        "- [Usage](#usage)\n"
        "- [Error Handling](#error-handling)\n"
        "- [Examples](#examples)\n"
        "- [API Coverage](#api-coverage)\n"
        "- [Official Documentation](#official-documentation)\n"
        "- [Sponsor](#sponsor)\n"
        "- [License](#license)\n\n"
        "</details>\n\n"
        "## Features\n\n"
        f"Coverage: `{package_name}` covers the primary {display_name} workflows for Dart and Flutter applications.\n\n"
        "### Core API surface\n\n"
        "- TODO: summarize the main resources exposed by the client\n"
        "- TODO: summarize streaming, tool calling, or multimodal support\n\n"
        "## Why choose this client?\n\n"
        "- Pure Dart client with no Flutter dependency\n"
        "- Type-safe request and response models\n"
        "- Multi-platform support for Dart and Flutter projects\n\n"
        "## Quickstart\n\n"
        "```yaml\n"
        "dependencies:\n"
        f"  {package_name}: ^{version}\n"
        "```\n\n"
        "```dart\n"
        f"import 'package:{package_name}/{package_name}.dart';\n\n"
        "Future<void> main() async {\n"
        "  // TODO: initialize the client and make a first request.\n"
        "}\n"
        "```\n\n"
        "## Configuration\n\n"
        "<details>\n"
        "<summary><b>Configuration options</b></summary>\n\n"
        "Document environment variables, base URLs, auth providers, and retry settings here.\n\n"
        "</details>\n\n"
        "## Usage\n\n"
        "### Common tasks\n\n"
        "<details>\n"
        "<summary><b>How do I make my first request?</b></summary>\n\n"
        "Briefly explain the primary request and how to read its result.\n\n"
        "```dart\n"
        f"import 'package:{package_name}/{package_name}.dart';\n\n"
        "Future<void> main() async {\n"
        "  // TODO: add a self-contained example.\n"
        "}\n"
        "```\n\n"
        "→ [Full example](example/example.dart)\n\n"
        "</details>\n\n"
        "## Error Handling\n\n"
        "<details>\n"
        "<summary><b>Handle API and transport failures</b></summary>\n\n"
        "```dart\n"
        f"import 'package:{package_name}/{package_name}.dart';\n\n"
        "Future<void> main() async {\n"
        "  // TODO: document the package-specific exception types.\n"
        "}\n"
        "```\n\n"
        "</details>\n\n"
        "## Examples\n\n"
        "| Example | Description |\n"
        "|---------|-------------|\n"
        "| [`example.dart`](example/example.dart) | TODO: add description |\n\n"
        "## API Coverage\n\n"
        "| API | Status |\n"
        "|-----|--------|\n"
        "| TODO | ✅ Full |\n\n"
        f"## Official Documentation\n\n"
        f"- [{display_name} API Reference]({api_url or 'https://example.com/docs'})\n\n"
        "## Sponsor\n\n"
        f"{SPONSOR_PARAGRAPH}\n\n"
        f"{SPONSOR_WIDGET}\n\n"
        "## License\n\n"
        "This package is licensed under the [MIT License](LICENSE).\n\n"
        f"This is a community-maintained package and is not affiliated with or endorsed by {display_name}.\n"
    )


def _normalize_llms_text(text: str) -> str:
    normalized = MARKDOWN_LINK_RE.sub(
        lambda match: match.group("label") or "",
        text,
    )
    normalized = MARKDOWN_DECORATION_RE.sub("", normalized)
    normalized = HTML_TAG_RE.sub("", normalized)
    normalized = re.sub(r"\s+", " ", normalized).strip()
    normalized = re.sub(r"(?i)^unofficial\b[\s:,-]*", "", normalized).strip()
    if normalized and normalized[0].islower():
        normalized = normalized[0].upper() + normalized[1:]
    return normalized



def _first_sentence(text: str) -> str:
    normalized = re.sub(r"\s+", " ", text).strip()
    if not normalized:
        return ""
    match = re.search(r"(.+?\.)\s", normalized)
    return match.group(1) if match else normalized


def _ensure_sentence(text: str) -> str:
    normalized = text.strip()
    if not normalized:
        return ""
    if normalized.endswith((".", "!", "?")):
        return normalized
    return f"{normalized}."


def _parse_pubspec_scalar(value: str) -> str:
    normalized = value.strip()
    if not normalized:
        return ""
    if normalized[0] in {'"', "'"} and normalized[-1] == normalized[0]:
        try:
            parsed = ast.literal_eval(normalized)
        except (SyntaxError, ValueError):
            return normalized[1:-1]
        return parsed if isinstance(parsed, str) else str(parsed)
    return normalized


def _read_pubspec_metadata(path: Path) -> dict[str, str]:
    if toolkit_config.HAS_YAML and toolkit_config.yaml is not None:
        pubspec = read_structured_file(path)
        if not isinstance(pubspec, dict):
            raise ToolkitError(f"pubspec.yaml at {path} must parse to an object")
        melos = pubspec.get("melos", {})
        melos_repository = str(melos.get("repository", "")).strip() if isinstance(melos, dict) else ""
        return {
            "name": str(pubspec.get("name", "")).strip(),
            "description": str(pubspec.get("description", "")).strip(),
            "repository": str(pubspec.get("repository", "")).strip(),
            "homepage": str(pubspec.get("homepage", "")).strip(),
            "melos_repository": melos_repository,
        }

    metadata = {
        "name": "",
        "description": "",
        "repository": "",
        "homepage": "",
        "melos_repository": "",
    }
    melos_indent: int | None = None
    for raw_line in path.read_text().splitlines():
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        match = PUBSPEC_FIELD_RE.match(raw_line)
        if not match:
            continue
        indent = len(match.group("indent"))
        key = match.group("key")
        value = match.group("value")

        if melos_indent is not None and indent <= melos_indent:
            melos_indent = None

        if indent == 0:
            if key == "melos" and not value:
                melos_indent = indent
                continue
            if key in metadata and value is not None:
                metadata[key] = _parse_pubspec_scalar(value)
            continue

        if melos_indent is not None and key == "repository" and value is not None:
            metadata["melos_repository"] = _parse_pubspec_scalar(value)

    return metadata


@functools.lru_cache(maxsize=None)
def _repo_metadata(repo_root: Path) -> dict[str, str]:
    pubspec = _read_pubspec_metadata(repo_root / "pubspec.yaml")
    repository = pubspec["melos_repository"]
    if not repository:
        repository = pubspec["repository"] or pubspec["homepage"]
    if not repository:
        raise ToolkitError("Workspace pubspec.yaml must define a repository URL for llms.txt generation")

    base_url = repository.rstrip("/")
    for marker in ("/tree/", "/blob/"):
        if marker in base_url:
            base_url = base_url.split(marker, 1)[0]
            break

    return {
        "description": pubspec["description"],
        "repository": base_url,
        "blob_base": f"{base_url}/blob/main",
        "tree_base": f"{base_url}/tree/main",
    }


def _blob_url(repo_root: Path, path: Path) -> str:
    metadata = _repo_metadata(repo_root)
    return f"{metadata['blob_base']}/{path.relative_to(repo_root).as_posix()}"


def _tree_url(repo_root: Path, path: Path) -> str:
    metadata = _repo_metadata(repo_root)
    return f"{metadata['tree_base']}/{path.relative_to(repo_root).as_posix()}"


def _example_heading_for_line(headings: list[dict[str, Any]], line_number: int) -> dict[str, Any] | None:
    previous: dict[str, Any] | None = None
    for heading in headings:
        if heading["line"] > line_number:
            break
        previous = heading
    return previous


def _example_description_from_filename(filename: str, package_name: str) -> str:
    stem = Path(filename).stem
    if stem in {package_name, f"{package_name}_example"}:
        return "Package overview example."
    cleaned = stem.removesuffix("_example").replace("_", " ").strip()
    if not cleaned:
        return "Example."
    return _ensure_sentence(f"{cleaned.capitalize()} example")


def _table_cell_description(readme: str, match: re.Match[str]) -> str | None:
    """Extract a description from the table cell following the link match.

    Looks for ``| link | description |`` patterns and returns the trimmed
    description text, or *None* when the match is not inside a table row or
    no meaningful description follows the link cell.
    """
    line_start = readme.rfind("\n", 0, match.start()) + 1
    line_end = readme.find("\n", match.end())
    if line_end == -1:
        line_end = len(readme)
    line = readme[line_start:line_end]
    if not line.lstrip().startswith("|"):
        return None
    # Split on '|' and find the cell after the link.
    after_link = line[match.end() - line_start :]
    parts = after_link.split("|")
    # parts[0] is remainder of the link cell, parts[1] is the description cell
    if len(parts) < 2:
        return None
    desc = parts[1].strip()
    if not desc or desc == "---" or set(desc) <= {"-", " "}:
        return None
    return desc


def _readme_example_entries(
    readme: str, headings: list[dict[str, Any]], package_url: str
) -> list[dict[str, str]]:
    examples: list[dict[str, str]] = []
    seen: dict[str, int] = {}  # path -> index in examples list
    for match in README_EXAMPLE_LINK_RE.finditer(readme):
        example_path = _readme_example_path(match.group(1), package_url)
        if example_path is None:
            continue
        table_desc = _table_cell_description(readme, match)
        if example_path in seen:
            # Upgrade to table-cell description if the earlier entry used a
            # heading-based fallback (table descriptions are more specific).
            if table_desc:
                examples[seen[example_path]]["description"] = _ensure_sentence(table_desc)
            continue
        if table_desc:
            description = _ensure_sentence(table_desc)
        else:
            line_number = readme.count("\n", 0, match.start()) + 1
            heading = _example_heading_for_line(headings, line_number)
            description = "Example."
            if heading is not None:
                description = _ensure_sentence(_normalize_llms_text(heading["title"]))
        seen[example_path] = len(examples)
        examples.append({"path": example_path, "description": description})
    return examples


def _render_link_sections(sections: list[tuple[str, list[dict[str, Any]]]]) -> list[str]:
    lines: list[str] = []
    for title, items in sections:
        if not items:
            continue
        lines.extend([f"## {title}", ""])
        for item in items:
            line = f"- [{item['label']}]({item['url']})"
            tokens = item.get("tokens")
            if isinstance(tokens, int) and tokens > 0:
                line += f" ({format_token_count(tokens)} tokens)"
            if item.get("description"):
                line += f": {item['description']}"
            lines.append(line)
        lines.append("")
    return lines


def _render_llms_document(
    *,
    title: str,
    summary: str,
    sections: list[tuple[str, list[dict[str, Any]]]],
    intro: str | None = None,
    footer: str | None = None,
) -> str:
    lines = [f"# {title}", "", f"> {summary}", ""]
    if intro:
        lines.extend([intro, ""])
    lines.extend(_render_link_sections(sections))
    if footer:
        lines.extend([footer, ""])
    return "\n".join(lines).rstrip() + "\n"


def _shift_markdown_headings(markdown: str, *, level_delta: int) -> str:
    shifted_lines: list[str] = []
    in_fence = False
    for line in markdown.splitlines():
        stripped = line.strip()
        if README_FENCE_RE.match(stripped):
            in_fence = not in_fence
            shifted_lines.append(line)
            continue
        if in_fence:
            shifted_lines.append(line)
            continue
        match = MARKDOWN_ATX_HEADING_RE.match(line)
        if not match:
            shifted_lines.append(line)
            continue
        level = max(1, min(len(match.group(1)) + level_delta, 6))
        shifted_lines.append(f"{'#' * level}{match.group(2)}")
    return "\n".join(shifted_lines)


def _render_llms_context_file(
    *,
    title: str,
    intro: str,
    sources: list[dict[str, Any]],
) -> str:
    lines = [f"# {title}", "", intro, ""]
    for source in sources:
        content = _shift_markdown_headings(source["content"].strip(), level_delta=2).strip()
        if not content:
            continue
        lines.extend(
            [
                f"## Source: {source['path']}",
                "",
                f"Canonical URL: {source['url']}",
                "",
                content,
                "",
            ]
        )
    return "\n".join(lines).rstrip() + "\n"


def _package_snapshot(repo_root: Path, package_root: Path) -> dict[str, Any]:
    pubspec_path = package_root / "pubspec.yaml"
    pubspec = _read_pubspec_metadata(pubspec_path)
    package_name = pubspec["name"] or package_root.name
    package_description = pubspec["description"]

    readme_path = package_root / "README.md"
    readme = read_text(readme_path) if readme_path.exists() else ""
    headings = _readme_headings(readme) if readme else []
    h1_title = next((heading["title"] for heading in headings if heading["level"] == 1), package_name)
    summary_source = _extract_opening_paragraph(readme) or package_description
    summary = _ensure_sentence(_first_sentence(_normalize_llms_text(summary_source or package_description)))

    docs: list[dict[str, Any]] = []
    if readme_path.exists():
        docs.append(
            {
                "label": "README",
                "url": _blob_url(repo_root, readme_path),
                "description": "Primary package documentation with installation, configuration, and usage examples.",
                "tokens": count_tokens(readme),
            }
        )
    changelog_path = package_root / "CHANGELOG.md"
    if changelog_path.exists():
        docs.append(
            {
                "label": "CHANGELOG",
                "url": _blob_url(repo_root, changelog_path),
                "description": "Release history and version-by-version changes.",
                "tokens": count_tokens(read_text(changelog_path)),
            }
        )
    migration_path = package_root / "MIGRATION.md"
    if migration_path.exists():
        docs.append(
            {
                "label": "MIGRATION",
                "url": _blob_url(repo_root, migration_path),
                "description": "Upgrade notes and breaking-change guidance.",
                "tokens": count_tokens(read_text(migration_path)),
            }
        )

    examples: list[dict[str, Any]] = []
    package_url = _blob_url(repo_root, readme_path).removesuffix("/README.md")
    for example in _readme_example_entries(readme, headings, package_url):
        example_path = package_root / example["path"]
        if not example_path.exists():
            continue
        examples.append(
            {
                "label": Path(example["path"]).name,
                "url": _blob_url(repo_root, example_path),
                "description": example["description"],
                "tokens": count_tokens(read_text(example_path)),
            }
        )
    if not examples:
        examples_dir = package_root / "example"
        if examples_dir.exists():
            for example_path in sorted(examples_dir.glob("*.dart")):
                examples.append(
                    {
                        "label": example_path.name,
                        "url": _blob_url(repo_root, example_path),
                        "description": _example_description_from_filename(example_path.name, package_name),
                        "tokens": count_tokens(read_text(example_path)),
                    }
                )

    optional: list[dict[str, Any]] = [
        {
            "label": "Package directory",
            "url": _tree_url(repo_root, package_root),
            "description": "Source tree, pubspec, and package-local files.",
        }
    ]

    tokens_total = sum(
        item["tokens"]
        for item in (*docs, *examples)
        if isinstance(item.get("tokens"), int)
    )

    return {
        "name": package_name,
        "display_name": h1_title,
        "description": package_description,
        "repository": pubspec["repository"],
        "package_root": package_root,
        "readme_path": readme_path,
        "readme_url": _blob_url(repo_root, readme_path) if readme_path.exists() else "",
        "readme_content": readme,
        "summary": summary or _ensure_sentence(_normalize_llms_text(package_description)) or package_name,
        "docs": docs,
        "examples": examples,
        "optional": optional,
        "tokens_total": tokens_total,
    }


def _render_package_llms_txt(repo_root: Path, package_info: dict[str, Any]) -> str:
    del repo_root  # Package links are precomputed in package_info.
    tokens_total = package_info.get("tokens_total", 0)
    footer = (
        f"**Total: {format_token_count(tokens_total)} tokens**"
        if isinstance(tokens_total, int) and tokens_total > 0
        else None
    )
    # Point agents to the installed version. Links to main may describe unreleased APIs.
    skills = sorted(
        path.parent.name
        for path in (package_info["package_root"] / "skills").glob("*/SKILL.md")
        if path.is_file()
    )
    intro = None
    if skills:
        names = ", ".join(f"`{name}`" for name in skills)
        intro = f"For this package version, run `dart run skills@ get` to install {names}."

    return _render_llms_document(
        title=package_info["display_name"],
        summary=package_info["summary"],
        intro=intro,
        sections=[
            ("Docs", package_info["docs"]),
            ("Examples", package_info["examples"]),
            ("Optional", package_info["optional"]),
        ],
        footer=footer,
    )


def _package_llms_output(repo_root: Path, package_info: dict[str, Any]) -> dict[str, Any]:
    path = package_info["package_root"] / "llms.txt"
    return {
        "label": package_info["name"],
        "path": path,
        "url": _blob_url(repo_root, path),
        "content": _render_package_llms_txt(repo_root, package_info),
        "description": package_info["summary"],
        "tokens": package_info.get("tokens_total", 0),
    }


def _discover_repo_packages(repo_root: Path) -> list[dict[str, Any]]:
    packages_dir = repo_root / "packages"
    if not packages_dir.exists():
        raise ToolkitError(f"Repo root does not contain a packages directory: {repo_root}")
    snapshots = [
        _package_snapshot(repo_root, path.parent)
        for path in sorted(packages_dir.glob("*/pubspec.yaml"))
    ]
    return sorted(snapshots, key=lambda item: item["name"])


def _render_root_llms_txt(
    repo_root: Path,
    package_llms_outputs: list[dict[str, Any]],
) -> str:
    metadata = _repo_metadata(repo_root)
    readme_path = repo_root / "README.md"
    package_links: list[dict[str, Any]] = [
        {
            "label": package_output["label"],
            "url": package_output["url"],
            "description": package_output["description"],
            "tokens": package_output.get("tokens", 0),
        }
        for package_output in package_llms_outputs
    ]
    optional_links: list[dict[str, Any]] = []
    if readme_path.exists():
        optional_links.append(
            {
                "label": "Repository README",
                "url": _blob_url(repo_root, readme_path),
                "description": "Workspace overview, package comparison, and ecosystem guidance.",
                "tokens": count_tokens(read_text(readme_path)),
            }
        )
    return _render_llms_document(
        title="AI Clients Dart",
        summary=_ensure_sentence(_normalize_llms_text(metadata["description"])),
        intro=(
            "Start with the package llms.txt hub that matches your provider or runtime. "
            "Each linked hub points to the package docs, examples, and optional references."
        ),
        sections=[
            ("Packages", package_links),
            ("Optional", optional_links),
        ],
    )


def _render_root_llms_ctx_txt(
    repo_root: Path,
    package_llms_outputs: list[dict[str, Any]],
) -> str:
    sources = [
        {
            "path": package_output["path"].relative_to(repo_root).as_posix(),
            "url": package_output["url"],
            "content": package_output["content"],
        }
        for package_output in package_llms_outputs
    ]
    return _render_llms_context_file(
        title="AI Clients Dart Context",
        intro="This file concatenates the per-package llms.txt sources linked from llms.txt in link order.",
        sources=sources,
    )


def _render_root_llms_ctx_full_txt(
    repo_root: Path,
    package_llms_outputs: list[dict[str, Any]],
) -> str:
    sources = [
        {
            "path": package_output["path"].relative_to(repo_root).as_posix(),
            "url": package_output["url"],
            "content": package_output["content"],
        }
        for package_output in package_llms_outputs
    ]
    readme_path = repo_root / "README.md"
    if readme_path.exists():
        sources.append(
            {
                "path": readme_path.relative_to(repo_root).as_posix(),
                "url": _blob_url(repo_root, readme_path),
                "content": read_text(readme_path),
            }
        )
    return _render_llms_context_file(
        title="AI Clients Dart Full Context",
        intro="This file concatenates all markdown sources linked from llms.txt, including Optional links, in link order.",
        sources=sources,
    )


def _metadata_path(config: ToolkitConfig) -> Path:
    return config.specs_dir / "spec_metadata.json"


def _load_spec_metadata(config: ToolkitConfig) -> dict[str, Any]:
    return read_json_file(_metadata_path(config), {"specs": {}})


def _write_spec_metadata(
    config: ToolkitConfig,
    spec_name: str,
    spec_payload: dict[str, Any],
    source_url: str,
) -> None:
    metadata = _load_spec_metadata(config)
    specs = metadata.setdefault("specs", {})
    current = specs.get(spec_name, {})
    current_version = spec_payload.get("info", {}).get("version", "unknown")
    previous_version = current.get("current_version")
    history = list(current.get("version_history", []))
    if previous_version and previous_version != current_version:
        history.insert(
            0,
            {
                "version": previous_version,
                "fetched_at": current.get("last_fetched"),
            },
        )
        history = history[:MAX_VERSION_HISTORY]

    specs[spec_name] = {
        "title": spec_payload.get("info", {}).get("title", "Unknown"),
        "current_version": current_version,
        "last_fetched": datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"),
        "source_url": source_url,
        "version_history": history,
    }
    write_json(_metadata_path(config), metadata)


def _parse_stats_field(content: str, field: str) -> str | None:
    pattern = rf"^\s*{re.escape(field)}\s*:\s*['\"]?([^'\"\n]+)['\"]?\s*$"
    match = re.search(pattern, content, re.MULTILINE)
    return match.group(1).strip() if match else None


def _preflight_payload(config: ToolkitConfig, spec_name: str, spec: SpecConfig) -> dict[str, Any]:
    payload: dict[str, Any] = {
        "configured": False,
        "online": False,
        "latest_url": None,
        "latest_hash": None,
        "pinned_url": spec.url,
        "pinned_hash": None,
        "current_source_url": None,
        "current_version": None,
        "outdated": None,
    }

    metadata = _load_spec_metadata(config)
    current = metadata.get("specs", {}).get(spec_name, {})
    payload["current_source_url"] = current.get("source_url")
    payload["current_version"] = current.get("current_version")
    payload["pinned_hash"] = extract_hash_from_url(spec.url)

    stats_url = config.preflight.get("stats_url")
    if not stats_url:
        payload["status"] = "not_configured"
        return payload

    payload["configured"] = True
    payload["pinned_hash"] = extract_hash_from_url(spec.url)
    stats_field = config.preflight.get("stats_field", "openapi_spec_url")
    stats_text, error = fetch_remote_document(stats_url, None, None)
    if stats_text is None:
        payload["status"] = "offline"
        payload["error"] = error
        return payload

    payload["online"] = True
    latest_url = _parse_stats_field(stats_text, stats_field)
    if not latest_url:
        payload["status"] = "unparsed"
        payload["stats_field"] = stats_field
        return payload

    payload["status"] = "ok"
    payload["latest_url"] = latest_url
    payload["latest_hash"] = extract_hash_from_url(latest_url)
    if spec.url:
        payload["outdated"] = latest_url != spec.url
    return payload


def command_create(args: Any) -> tuple[int, dict[str, Any]]:
    validate_identifier(args.package_name, "package name")
    if bool(args.spec_url) == bool(args.spec_file):
        raise ToolkitError("Provide exactly one of --spec-url or --spec-file")

    if getattr(args, "repo_root", None):
        repo_root = Path(args.repo_root).resolve()
        if not (repo_root / "pubspec.yaml").exists():
            raise ToolkitError(f"Repo root does not contain pubspec.yaml: {repo_root}")
    else:
        repo_root = repo_root_from_path(Path.cwd())
    shortname = args.shortname or args.package_name.removesuffix("_dart")
    validate_identifier(shortname, "shortname")
    package_root = (repo_root / args.output_root / args.package_name).resolve()
    validate_output_path(package_root, [repo_root])
    requires_auth = bool(args.auth_env_var)
    bootstrap_api_key = next(
        (value for env_var in args.auth_env_var if (value := os.environ.get(env_var))),
        None,
    )

    if args.spec_file:
        spec_payload = _load_spec_payload(args.spec_file.resolve())
    else:
        document, error = fetch_remote_document(
            args.spec_url,
            bootstrap_api_key,
            AuthConfig(location="header", name="Authorization", prefix="Bearer ") if requires_auth else None,
        )
        if error:
            raise ToolkitError(f"Failed to fetch spec from {args.spec_url}: {error}")
        spec_payload = read_structured_text(document or "", source=args.spec_url or "remote spec")
        if not isinstance(spec_payload, dict):
            raise ToolkitError("Fetched spec must parse to an object")

    manifest = _build_initial_manifest_from_spec(
        spec=spec_payload,
        package_name=args.package_name,
        spec_name="main",
        models_dir="lib/src/models",
    )

    skill_name = f"openapi-{shortname}"
    config_dir = package_root / ".agents" / "skills" / skill_name / "config"
    skill_dir = config_dir.parent
    specs_dir = package_root / "specs"
    creation_plan_path = skill_dir / "creation-plan.md"

    package_json = {
        "name": args.package_name,
        "display_name": args.display_name,
        "barrel_file": f"lib/{args.package_name}.dart",
        "models_dir": "lib/src/models",
        "resources_dir": "lib/src/resources",
        "tests_dir": "test/unit/models",
        "examples_dir": "example",
        "skip_files": ["copy_with_sentinel.dart", "common.dart"],
        "internal_barrel_files": [],
        "pr_title_prefix": f"feat({args.package_name})",
        "changelog_title": f"{args.display_name} API Changelog",
    }
    specs_json = {
        "specs": {
            "main": {
                "name": args.display_name,
                "local_file": "openapi.json",
                "fetch_mode": "remote" if args.spec_url else "local_file",
                "url": args.spec_url,
                "requires_auth": requires_auth,
                "auth_env_vars": args.auth_env_var,
                "auth": {
                    "location": "header",
                    "name": "Authorization",
                    "prefix": "Bearer ",
                }
                if requires_auth
                else None,
                "description": f"{args.display_name} API",
                "source_file": "specs/openapi.source.json" if args.spec_file else None,
                "audit": {
                    "excluded_schemas": [],
                    "schema_aliases": {},
                },
            }
        },
        "specs_dir": f"packages/{args.package_name}/specs",
        "output_dir": str(default_output_dir(args.package_name)),
        "preflight": {},
    }
    if not args.spec_file:
        specs_json["specs"]["main"].pop("source_file")
    if not requires_auth:
        specs_json["specs"]["main"].pop("auth")
    documentation_json = {
        "removed_apis": [],
        "tool_properties": {},
        "excluded_resources": ["base_resource"],
        "resource_to_example": {},
        "excluded_from_examples": [],
        "drift_patterns": [],
    }

    root_pubspec = repo_root / "pubspec.yaml"
    updated_workspace = _workspace_pubspec_update(root_pubspec, f"packages/{args.package_name}")
    spec_source_path = specs_dir / ("openapi.source.json" if args.spec_file else "openapi.json")
    canonical_spec_path = specs_dir / "openapi.json"
    license_content = "" if args.dry_run else (repo_root / "LICENSE").read_text()
    package_description = f"Dart client for the {args.display_name} API."
    readme_content = _render_readme_scaffold(
        repo_root,
        package_name=args.package_name,
        display_name=args.display_name,
        version="0.1.0",
        api_url=_readme_api_url(args.spec_url),
    )

    writes = {
        package_root / "pubspec.yaml": (
            f"name: {args.package_name}\n"
            f"description: {package_description}\n"
            "version: 0.1.0\n"
            f"repository: https://github.com/davidmigloz/ai_clients_dart/tree/main/packages/{args.package_name}\n"
            f"issue_tracker: https://github.com/davidmigloz/ai_clients_dart/issues?q=label:p:{args.package_name}\n"
            "homepage: https://github.com/davidmigloz/ai_clients_dart\n\n"
            "environment:\n"
            '  sdk: ">=3.9.0 <4.0.0"\n'
            "resolution: workspace\n\n"
            "dependencies:\n"
            "  http: ^1.6.0\n"
            "  logging: ^1.3.0\n"
            "  meta: ^1.16.0\n\n"
            "dev_dependencies:\n"
            "  test: ^1.26.2\n"
            "  mocktail: ^1.0.4\n"
            "  coverage: ^1.15.0\n"
        ),
        package_root / "README.md": readme_content,
        package_root / "CHANGELOG.md": "## 0.1.0\n\n- Initial bootstrap.\n",
        package_root / "dart_test.yaml": "tags:\n  integration:\n    description: >\n      Register the integration tag to suppress warnings. Integration tests\n      require API keys. Run with: dart test --tags integration\n",
        package_root / "example" / "example.dart": _render_example_scaffold(args.package_name),
        package_root / "lib" / f"{args.package_name}.dart": "library;\n",
        config_dir / "package.json": json.dumps(package_json, indent=2) + "\n",
        config_dir / "specs.json": json.dumps(specs_json, indent=2) + "\n",
        config_dir / "manifest.json": json.dumps(manifest, indent=2) + "\n",
        config_dir / "documentation.json": json.dumps(documentation_json, indent=2) + "\n",
        skill_dir / "SKILL.md": _render_skill_markdown(
            args.package_name,
            args.display_name,
            shortname,
            args.auth_env_var,
            ["main"],
            ["references/package-guide.md", "references/implementation-patterns.md", "references/REVIEW_CHECKLIST.md"],
        ),
        skill_dir / "references" / "package-guide.md": _render_package_guide(args.package_name, shortname),
        skill_dir / "references" / "implementation-patterns.md": _render_impl_patterns(args.package_name),
        skill_dir / "references" / "REVIEW_CHECKLIST.md": _render_review_checklist(),
        skill_dir / "agents" / "openai.yaml": _default_skill_yaml(skill_name, args.display_name, "OpenAPI"),
        creation_plan_path: _creation_plan(args.package_name, args.display_name, shortname, manifest),
        package_root / "LICENSE": license_content,
    }
    if args.spec_file:
        writes[spec_source_path] = json.dumps(spec_payload, indent=2) + "\n"
        writes[canonical_spec_path] = json.dumps(spec_payload, indent=2) + "\n"
    else:
        writes[canonical_spec_path] = json.dumps(spec_payload, indent=2) + "\n"

    directories = [
        package_root / "lib" / "src" / "client",
        package_root / "lib" / "src" / "models",
        package_root / "lib" / "src" / "resources",
        package_root / "lib" / "src" / "auth",
        package_root / "lib" / "src" / "interceptors",
        package_root / "lib" / "src" / "errors",
        package_root / "lib" / "src" / "extensions",
        package_root / "lib" / "src" / "utils",
        package_root / "test" / "unit",
        package_root / "test" / "integration",
        package_root / "example",
        specs_dir,
    ]

    if not args.dry_run:
        for directory in directories:
            directory.mkdir(parents=True, exist_ok=True)
        for path, content in writes.items():
            _write_file(path, content)
        root_pubspec.write_text(updated_workspace)

    return EXIT_SUCCESS, {
        "command": "create",
        "package": args.package_name,
        "display_name": args.display_name,
        "package_root": str(package_root),
        "skill_dir": str(skill_dir),
        "creation_plan": str(creation_plan_path),
        "repo_root": str(repo_root),
        "dry_run": args.dry_run,
        "files": [str(path.relative_to(repo_root)) for path in sorted(writes)],
        "directories": [str(path.relative_to(repo_root)) for path in directories],
        "workspace_updated": True,
        "summary": {
            "type_count": len(manifest["types"]),
            "enum_count": sum(1 for entry in manifest["types"].values() if entry["kind"] == "enum"),
        },
    }


def command_fetch(args: Any) -> tuple[int, dict[str, Any]]:
    config = load_toolkit_config(args.config_dir)
    spec_name, spec = config.get_spec(args.spec_name)
    target = config.fetched_spec_path(spec_name)

    payload: dict[str, Any] = {
        "command": "fetch",
        "surface": config.manifest.surface,
        "spec_name": spec_name,
        "fetch_mode": spec.fetch_mode,
        "output": str(target),
        "dry_run": args.dry_run,
    }

    if args.preflight_only:
        payload["preflight"] = _preflight_payload(config, spec_name, spec)
        return EXIT_SUCCESS, payload

    if spec.fetch_mode == "remote":
        # Auto-check preflight when a preflight config exists
        preflight_info: dict[str, Any] | None = None
        if config.preflight.get("stats_url"):
            try:
                preflight_info = _preflight_payload(config, spec_name, spec)
                payload["preflight"] = preflight_info
            except Exception as exc:
                payload["preflight_error"] = str(exc)
                preflight_info = None

        urls = [spec.url, *spec.fallback_urls]
        # If preflight indicates a newer URL, try it first
        if (
            preflight_info
            and preflight_info.get("outdated")
            and preflight_info.get("latest_url")
        ):
            latest_url = preflight_info["latest_url"]
            urls = [latest_url] + [u for u in urls if u != latest_url]

        last_error = None
        document = None
        for url in [candidate for candidate in urls if candidate]:
            document, last_error = fetch_remote_document(url, get_api_key(spec), spec.resolved_auth)
            if document:
                payload["source_url"] = url
                break
        if not document:
            raise ToolkitError(f"Failed to fetch spec '{spec_name}': {last_error}")
        spec_payload = read_structured_text(
            document,
            source=payload.get("source_url") or spec.url or f"spec '{spec_name}'",
        )
        if not isinstance(spec_payload, dict):
            raise ToolkitError(f"Spec '{spec_name}' must parse to an object")
        if not args.dry_run:
            target.parent.mkdir(parents=True, exist_ok=True)
            write_json(target, spec_payload)
            if payload.get("source_url"):
                _write_spec_metadata(config, spec_name, spec_payload, payload["source_url"])
                # Update pinned URL in specs.json only when preflight discovered a newer URL
                fetched_url = payload["source_url"]
                if (
                    fetched_url != spec.url
                    and preflight_info
                    and preflight_info.get("outdated")
                    and fetched_url == preflight_info.get("latest_url")
                ):
                    specs_json_path = config.config_dir / "specs.json"
                    specs_json = read_json_file(specs_json_path, {})
                    spec_entry = specs_json.get("specs", {}).get(spec_name)
                    if spec_entry is not None:
                        spec_entry["url"] = fetched_url
                        write_json(specs_json_path, specs_json)
    elif spec.fetch_mode == "local_file":
        if not spec.source_file:
            raise ToolkitError(f"Spec '{spec_name}' uses fetch_mode=local_file but no source_file is configured")
        source = config.resolve_package_path(spec.source_file)
        spec_payload = _load_spec_payload(source)
        payload["source_file"] = str(source)
        if not args.dry_run:
            target.parent.mkdir(parents=True, exist_ok=True)
            write_json(target, spec_payload)
    else:
        raise ToolkitError(f"Unsupported fetch_mode '{spec.fetch_mode}'")

    if "spec_payload" not in locals():
        spec_payload = _load_spec_payload(target)
    payload["summary"] = _summarize_surface_payload(config.manifest.surface, spec_payload)
    return EXIT_SUCCESS, payload


def _summarize_surface_payload(surface: str, payload: dict[str, Any]) -> dict[str, Any]:
    if surface == "openapi":
        return {
            "endpoint_count": len(_extract_openapi_endpoints(payload)),
            "schema_count": len(payload.get("components", {}).get("schemas", {})),
            "version": payload.get("info", {}).get("version"),
            "title": payload.get("info", {}).get("title"),
        }
    message_types = payload.get("message_types", {})
    return {
        "client_message_count": len(message_types.get("client", {})),
        "server_message_count": len(message_types.get("server", {})),
        "config_type_count": len(payload.get("config_types", {})),
        "enum_count": len(payload.get("enums", {})),
        "version": payload.get("info", {}).get("version"),
        "title": payload.get("info", {}).get("title"),
    }


def command_describe(args: Any) -> tuple[int, dict[str, Any]]:
    config = load_toolkit_config(args.config_dir)
    selected_spec_name = _resolve_selected_spec_name(config, args.spec_name, type_name=args.type_name)
    spec_name, spec = config.get_spec(selected_spec_name)
    payload: dict[str, Any] = {
        "command": "describe",
        "surface": config.manifest.surface,
        "package": {
            "name": config.package.name,
            "display_name": config.package.display_name,
            "package_root": str(config.package_root),
            "config_dir": str(config.config_dir),
        },
        "roots": {
            "repo_root": str(config.repo_root),
            "package_root": str(config.package_root),
            "specs_dir": str(config.specs_dir),
            "output_dir": str(config.output_dir),
        },
        "specs": {
            name: {
                "name": item.name,
                "fetch_mode": item.fetch_mode,
                "local_file": item.local_file,
                "canonical_path": str(config.canonical_spec_path(name)),
                "fetched_path": str(config.fetched_spec_path(name)),
                "requires_auth": item.requires_auth,
                "auth_env_vars": item.auth_env_vars,
                "auth": asdict(item.auth) if item.auth else None,
                "audit": asdict(item.audit),
                "experimental": item.experimental,
                "websocket_endpoints": item.websocket_endpoints,
            }
            for name, item in config.specs.items()
        },
        "preflight": config.preflight,
        "placement": config.manifest.placement,
        "coverage": config.manifest.coverage,
        "types": {},
    }
    if args.type_name:
        entry = _resolve_entry(config, args.type_name, args.spec_name)
        payload["types"][entry.key] = asdict(entry)
    else:
        payload["types"] = {
            entry.key: asdict(entry)
            for entry in sorted(_entries_for_spec(config, spec_name), key=lambda item: item.key)
        }
    payload["selected_spec"] = {
        "name": spec_name,
        "description": spec.description,
        "fetch_mode": spec.fetch_mode,
        "experimental": spec.experimental,
        "websocket_endpoints": spec.websocket_endpoints,
    }
    return EXIT_SUCCESS, payload


def command_review(args: Any) -> tuple[int, dict[str, Any]]:
    config = load_toolkit_config(args.config_dir)
    spec_name, _ = config.get_spec(args.spec_name)
    old_payload, new_payload = _load_old_new_payloads(config, spec_name, baseline=args.baseline, git_ref=args.git_ref)
    new_schemas: dict[str, dict[str, Any]] = {}
    if config.manifest.surface == "openapi":
        diff = _compare_openapi(old_payload, new_payload)
        new_schemas = _extract_openapi_schemas(new_payload)
    else:
        diff = _compare_websocket(old_payload, new_payload)
    changed_names = _changed_type_names(config, diff)
    missing_manifest = [name for name in changed_names if not _manifest_keys_for_schema(config, name, spec_name)]
    actions = []
    for name in missing_manifest:
        schema_info = new_schemas.get(name)
        target = "schema"
        if schema_info and schema_info["enum_values"]:
            if not _has_scaffoldable_enum_values(schema_info["enum_values"]):
                actions.append(f"Review the enum values for `{name}` and add a manifest mapping for its Dart representation.")
                continue
            target = "enum"
        if config.manifest.surface == "websocket":
            if name in new_payload.get("enums", {}):
                target = "enum"
            elif name in new_payload.get("config_types", {}):
                target = "config"
            else:
                target = "message"
        actions.append(
            f"Add manifest entry for `{name}` and scaffold it with `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py scaffold --config-dir {config.config_dir.relative_to(config.repo_root)} --spec-name {spec_name} --target {target} --name {name}`"
        )

    verify_exit, verify_payload = _verify_implementation(
        config,
        spec_name,
        "changed",
        None,
        args.baseline,
        args.git_ref,
        spec_payload=new_payload,
        diff=diff,
    )
    issues = list(verify_payload["issues"])
    coverage_gaps = verify_payload.get("coverage_gaps", [])
    for name in missing_manifest:
        issues.append(_type_issue("error", name, "Changed type has no manifest entry"))
    if coverage_gaps:
        actions.append("Address resource coverage gaps before final verification.")
    if verify_exit == EXIT_FAILURE:
        actions.append("Fix implementation verification errors for changed types.")

    changelog_text = _emit_review_changelog(config, diff)
    plan_text = _emit_review_plan(config, actions, issues)
    if args.changelog_out:
        path = validate_output_path(args.changelog_out, config.allowed_output_roots())
        _write_file(path, changelog_text)
    if args.plan_out:
        path = validate_output_path(args.plan_out, config.allowed_output_roots())
        _write_file(path, plan_text)

    payload = {
        "command": "review",
        "surface": config.manifest.surface,
        "spec_name": spec_name,
        "diff": diff,
        "changed_types": changed_names,
        "missing_manifest_entries": missing_manifest,
        "field_evidence": verify_payload["field_evidence"],
        "operation_evidence": verify_payload["operation_evidence"],
        "coverage_gaps": coverage_gaps,
        "issues": issues,
        "actions": actions,
        "summary": {
            "changed_type_count": len(changed_names),
            "missing_manifest_count": len(missing_manifest),
            "error_count": sum(1 for issue in issues if issue["level"] == "error"),
            "warning_count": sum(1 for issue in issues if issue["level"] == "warning"),
        },
    }
    exit_code = EXIT_FAILURE if any(issue["level"] == "error" for issue in issues) else EXIT_SUCCESS
    return exit_code, payload


def command_scaffold(args: Any) -> tuple[int, dict[str, Any]]:
    config = load_toolkit_config(args.config_dir)
    spec_name = _resolve_selected_spec_name(
        config,
        args.spec_name,
        type_name=None if args.target == "barrel" else args.name,
    )
    if args.target == "barrel":
        source = _render_barrel(config, args.name)
        class_name = args.name
    else:
        source, class_name = _render_scaffold(config, args.target, spec_name, args.name)
    output_path = args.output
    if not output_path:
        entry = None
        if args.target != "barrel":
            matches = _lookup_entries(config, args.name, args.spec_name or spec_name)
            entry = matches[0] if matches else None
        if entry and entry.file:
            output_path = config.resolve_package_path(entry.file)
        elif args.target == "barrel":
            output_path = config.resolve_package_path(args.name)
        else:
            output_path = config.package_root / config.package.models_dir / "common" / f"{snake_case(class_name)}.dart"
    else:
        output_path = validate_output_path(output_path, config.allowed_output_roots())
    if not args.dry_run:
        _write_file(output_path, source)
    return EXIT_SUCCESS, {
        "command": "scaffold",
        "target": args.target,
        "name": args.name,
        "output": str(output_path),
        "dry_run": args.dry_run,
        "preview": source,
    }


def command_verify(args: Any) -> tuple[int, dict[str, Any]]:
    config = load_toolkit_config(args.config_dir)
    type_name = args.type_name if args.scope == "type" else None
    spec_name = _resolve_selected_spec_name(config, args.spec_name, type_name=type_name)
    checks = ["implementation", "exports", "docs", "readme", "consistency"] if args.checks == "all" else [args.checks]

    results = {}
    exit_code = EXIT_SUCCESS
    for check in checks:
        if check == "implementation":
            result_exit, payload = _verify_implementation(
                config,
                spec_name,
                args.scope,
                args.type_name,
                args.baseline,
                args.git_ref,
            )
        elif check == "exports":
            result_exit, payload = _verify_exports(config)
        elif check == "docs":
            result_exit, payload = _verify_docs(config)
        elif check == "readme":
            result_exit, payload = _verify_readme(config)
        elif check == "consistency":
            result_exit, payload = _verify_consistency(
                config,
                spec_name,
                args.scope,
                args.type_name,
                args.baseline,
                args.git_ref,
            )
        else:  # pragma: no cover - argparse prevents this
            raise ToolkitError(f"Unsupported check '{check}'")
        results[check] = payload
        exit_code = max(exit_code, result_exit)

    payload = {
        "command": "verify",
        "checks": checks,
        "scope": args.scope,
        "results": results,
        "summary": {
            "warning_checks": [
                name
                for name, result in results.items()
                if any(issue.get("level") == "warning" for issue in result.get("issues", []))
            ],
            "failing_checks": [
                name
                for name, result in results.items()
                if any(
                    issue.get("level") == "error"
                    for issue in result.get("issues", [])
                ) or result.get("missing_exports")
            ]
        },
    }
    return exit_code, payload


def command_generate_llms_txt(args: Any) -> tuple[int, dict[str, Any]]:
    if getattr(args, "config_dir", None):
        config = load_toolkit_config(args.config_dir)
        package_info = _package_snapshot(config.repo_root, config.package_root)
        output_path = config.package_root / "llms.txt"
        content = _render_package_llms_txt(config.repo_root, package_info)
        if not args.dry_run:
            _write_file(output_path, content)
        return EXIT_SUCCESS, {
            "command": "generate-llms-txt",
            "mode": "package",
            "package": package_info["name"],
            "output": str(output_path),
            "dry_run": args.dry_run,
            "preview": content if args.dry_run else None,
        }

    if not getattr(args, "repo_root", None):
        raise ToolkitError("Provide either --config-dir or --repo-root")

    repo_root = Path(args.repo_root).resolve()
    if not (repo_root / "pubspec.yaml").exists():
        raise ToolkitError(f"Repo root does not contain pubspec.yaml: {repo_root}")

    packages = _discover_repo_packages(repo_root)
    root_llms_path = repo_root / "llms.txt"
    root_llms_ctx_path = repo_root / "llms-ctx.txt"
    root_llms_ctx_full_path = repo_root / "llms-ctx-full.txt"
    package_llms_outputs = [_package_llms_output(repo_root, package) for package in packages]
    root_content = _render_root_llms_txt(repo_root, package_llms_outputs)
    ctx_content = _render_root_llms_ctx_txt(repo_root, package_llms_outputs)
    ctx_full_content = _render_root_llms_ctx_full_txt(repo_root, package_llms_outputs)
    package_outputs = {
        package_output["label"]: {
            "path": str(package_output["path"]),
            "content": package_output["content"],
        }
        for package_output in package_llms_outputs
    }
    if not args.dry_run:
        _write_file(root_llms_path, root_content)
        _write_file(root_llms_ctx_path, ctx_content)
        _write_file(root_llms_ctx_full_path, ctx_full_content)
        for package_output in package_outputs.values():
            _write_file(Path(package_output["path"]), package_output["content"])
        legacy_path = repo_root / "llms-full.txt"
        if legacy_path.exists():
            legacy_path.unlink()

    return EXIT_SUCCESS, {
        "command": "generate-llms-txt",
        "mode": "repo",
        "repo_root": str(repo_root),
        "outputs": [
            str(root_llms_path),
            str(root_llms_ctx_path),
            str(root_llms_ctx_full_path),
            *(package_output["path"] for package_output in package_outputs.values()),
        ],
        "package_count": len(packages),
        "dry_run": args.dry_run,
        "preview": {
            "llms.txt": root_content if args.dry_run else None,
            "llms-ctx.txt": ctx_content if args.dry_run else None,
            "llms-ctx-full.txt": ctx_full_content if args.dry_run else None,
            "packages": {
                package_name: package_output["content"] if args.dry_run else None
                for package_name, package_output in package_outputs.items()
            },
        },
    }
