"""Reconcile the pinned reports, public probe results and Python adapter."""

import ast
import csv
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

import evidence
import index

prefix, directory, python = sys.argv[1:]
out = Path(directory)
src = Path(python) / "src/anthropic"
doc, manifest, rows = index.model()
schemas = doc["components"]["schemas"]
coverage, summary = evidence.verify(out)
paths, findings, counts = index.inventory(prefix)
if counts != json.loads((index.HERE / "final.json").read_bytes()):
    raise ValueError("Run index.py and inspect the changed identities")


def save(name, header, entries):
    with (out / f"{name}.tsv").open("w") as stream:
        writer = csv.writer(stream, delimiter="\t", lineterminator="\n")
        writer.writerow(header.split())
        writer.writerows(entries)
    summary[name] = {"rows": len(entries), "digest": index.digest(entries)}


def carrier(n):
    row = rows[n]
    source = row["source"]
    symbol = row["symbol"]
    tests = row["tests"]
    if n.startswith("BetaMemoryTool_20250818_"):
        source = "lib/src/models/tools/memory_command.dart"
        symbol = "MemoryCommand"
        tests = "test/unit/models/memory_command_test.dart"
    if n.endswith(("DataResidencyUpdateParams", "DataResidencyCreateParams")):
        source = "lib/src/resources/organization/organization_workspaces_resource.dart"
        symbol = "OrganizationWorkspacesResource"
    return symbol, source, tests


def encoder(n, key, source):
    if "Body_create_skill" in n:
        return "lib/src/resources/skills_resource.dart"
    if "ManagedSettings" in n and n.endswith("ModeParams"):
        return "lib/src/resources/organization/organization_admin_settings.dart"
    if n.endswith("CreateUserProfileActionUrlRequestBody"):
        return "lib/src/resources/user_profiles_resource.dart"
    if (
        n in ("BetaCreateUserProfileRequest", "BetaUpdateUserProfileRequestBody")
        and key != "policy_attestations"
    ):
        return "lib/src/models/user_profiles/current_user_profile_requests.dart"
    if (
        "Bedrock" in n
        and "resources/bedrock" in source
        and key in ("skills", "tools", "mcp_servers")
    ):
        return "lib/src/models/bedrock/bedrock_agent.dart"
    return source


def shape(s):
    if s.get("properties"):
        return "source"
    if "enum" in s:
        return "enum"
    if "anyOf" in s or "oneOf" in s:
        return "union"
    if "allOf" in s:
        return "alias"
    return "scalar or open JSON"


carriers = []
fields = []
decisions = {}
cache = {}
for n, k, chain, binding, _, _, side, _ in paths:
    symbol, source, tests = carrier(n)
    codec = coverage.get(n, {}).get("codec", "-")
    kind = shape(schemas[n])
    if codec != "-":
        kind = "error envelope" if codec == "ApiException" else "model projection"
    decisions[n] = kind
    carriers.append([n, k, side, kind, symbol, source, codec, tests])
    for key in schemas[n].get("properties", {}):
        file = source
        case = kind
        if n in coverage:
            if key not in coverage[n]["values"]:
                raise ValueError(f"No non-null case for {n}.{key}")
            if key == "output_format":
                case = "output_config.format"
        else:
            file = encoder(n, key, source)
            if file not in cache:
                cache[file] = (index.PACKAGE / file).read_text()
            wire = "files[]" if "Body_create_skill" in n and key == "files" else key
            if not re.search(r"""['"]""" + re.escape(wire) + r"""['"]""", cache[file]):
                raise ValueError(f"Inspect {n}.{key} in {file}")
        fields.append([n, key, side, case, file])
save(
    "carriers", "schema binding direction evidence symbol source probe tests", carriers
)
save("fields", "schema property direction evidence source", fields)
summary["evidence"] = dict(Counter(decisions.values()))


def disposition(group, i):
    n = i["name"]
    msg = i["message"]
    if group == "reference":
        return "-", (
            "imports"
            if n == "types"
            else "aliases"
            if "missing reference methods" in msg
            else "resource paths"
        )
    if group == "schema":
        return n, (
            "lookup" if "no Dart model match" in msg else "property scan"
        ) + " / " + decisions[n]
    schema = manifest[n].get("schema") or n
    if group == "consistency":
        if n == "SessionRosterEntry":
            # The roster union excludes inline agents. The thread union
            # contains both variants named by this specific diagnostic.
            schema = "BetaManagedAgentsSessionThreadAgentEntry"
        return schema, "variant contract"
    if msg.startswith("toString"):
        return schema, "partial diagnostic"
    if i["level"] == "warning":
        return schema, {
            "ThinkingDroppedInputTransformation": "rawReason",
            "SkillSource": "rawType",
        }[n]
    if "is optional" in msg:
        return schema, "default or normalization"
    if "generic parameter" in msg:
        return schema, "collection projection"
    dart = msg.split("'")[3]
    return schema, {
        "Map<String, dynamic>": "JSON representation",
        "DateTime": "date conversion",
        "String": "string representation",
    }.get(dart, "Dart representation")


audit = []
for group, i in findings:
    schema, reason = disposition(group, i)
    if group != "reference" and schema not in decisions:
        raise ValueError(f"No carrier for {group} {i['name']}")
    audit.append(
        [group, i["level"], i["name"], schema, reason, i.get("file", "-"), i["message"]]
    )
save(
    "decisions",
    "group severity finding schema disposition scanned_file message",
    sorted(audit),
)
summary["dispositions"] = dict(Counter(a[4] for a in audit))

# These are lookup aids. A path match does not establish a method signature.
resources = src / "resources"
names = {
    i["name"]
    for group, i in findings
    if group == "reference" and "no Dart counterpart" in i["message"]
}
with (index.ROWS.parent / "routes.tsv").open() as stream:
    routes = list(csv.DictReader(stream, delimiter="\t"))


def pathkey(path):
    return re.sub(
        r"[^a-z0-9]",
        "",
        re.sub(r"\{[^}]*\}", "", path.split("?")[0]).lower().removeprefix("/v1"),
    )


def literals(node):
    if isinstance(node, ast.JoinedStr):
        yield "".join(
            v.value if isinstance(v, ast.Constant) else "{}" for v in node.values
        )
    elif isinstance(node, ast.Constant) and isinstance(node.value, str):
        yield node.value
    else:
        for child in ast.iter_child_nodes(node):
            yield from literals(child)


references = []
for file in sorted(resources.rglob("*.py")):
    parts = file.relative_to(resources).with_suffix("").parts
    key = "_".join(
        p for i, p in enumerate(parts) if i == 0 or parts[i - 1] != p
    ).replace("_resource", "")
    if key not in names:
        continue
    paths = {
        pathkey(p)
        for p in literals(ast.parse(file.read_text()))
        if p.startswith("/v1/")
    }
    matched = [
        r["operation"] for r in routes if pathkey(r["operation"].split(" ")[1]) in paths
    ]
    if not matched and key != "beta_webhooks":
        raise ValueError(key)
    references.append(
        [key, str(file.relative_to(src)), ", ".join(matched) or "webhook verification"]
    )
if {r[0] for r in references} != names:
    raise ValueError("missing Python resources")
references.extend(
    [
        ["files", "delete, retrieve_metadata", "deleteFile, retrieve"],
        ["messages", "parse, stream", "parse extension, createStream / parseStream"],
        ["skills", "delete", "deleteSkill"],
    ]
)
save("resources", "resource module_or_methods related_routes_or_aliases", references)


def norm(n):
    return re.sub("[^a-z0-9]", "", n.lower()).removeprefix("beta")


init = ast.parse((src / "types/__init__.py").read_text())
imports = {
    a.asname or a.name: node.module
    for node in init.body
    if isinstance(node, ast.ImportFrom)
    for a in node.names
}
type_names = (
    next(i["message"] for g, i in findings if g == "reference" and i["name"] == "types")
    .split(": ")[1]
    .split(", ")
)
exact = defaultdict(list)
directed = defaultdict(list)
for n in sorted(schemas):
    exact[norm(n)].append(n)
    directed[norm(n).removeprefix("request").removeprefix("response")].append(n)


def related(n):
    if exact[norm(n)]:
        return "spelling", ", ".join(exact[norm(n)])
    aliases = directed[norm(n).removesuffix("param").removesuffix("object")]
    if aliases:
        return "direction", ", ".join(aliases)
    for pattern, carrier in [
        ("BrowserStateChange", "browser state content"),
        ("Error", "ApiException and errorDetails"),
        ("^annotations$", "Python future import"),
        ("_MEMBER_NAME_VALUES$", "Python constant"),
        ("MemberName|ToolsetToolUseBlock", "ToolsetAction"),
        ("Citation", "Citation and input citations"),
        ("^Parsed", "structured parsing helpers"),
        ("^Raw|InputJSONDelta", "MessageStreamEvent and ContentBlockDelta"),
        ("ToolResultBlock", "typed tool results"),
        ("ToolBash|ToolTextEditor", "BuiltInTool"),
        ("File", "FilesResource"),
        ("Skill", "SkillsResource"),
        ("UserProfile", "CurrentUserProfilesResource"),
        ("ModelList", "ModelsResource"),
        ("MessageCountTokens|MessageTokensCount", "TokenCountRequest and response"),
        ("MessageCreate", "MessageCreateRequest"),
        (
            "MessageParam|MessageContent|ContentBlockSource",
            "InputMessage and InputContentBlock",
        ),
        ("WebFetchBlock", "web fetch content"),
        ("OrganizationRole", "organization role values"),
        ("ThreadUnsupportedFeatureName", "thread feature detail"),
    ]:
        if re.search(pattern, n):
            return "family", carrier
    raise ValueError(n)


aliases = [[n, imports[n], *related(n)] for n in type_names]
save("imports", "name module relation candidates", aliases)
summary["imports_by_kind"] = dict(Counter(a[2] for a in aliases))
for suffix in ["changed", "review"]:
    report = json.loads(Path(f"{prefix}.{suffix}").read_bytes())
    if suffix == "changed":
        if report["results"]["implementation"]["selected_types"] or any(
            c.get("issues") or c.get("missing_exports") or c.get("selected_types")
            for c in report["results"].values()
        ):
            raise ValueError("Investigate changed-scope selection")
    elif any(
        changes for group in report["diff"].values() for changes in group.values()
    ) or any(report["summary"].values()):
        raise ValueError("Investigate staged contract drift")

print(json.dumps(summary, indent=2, sort_keys=True))
if summary != json.loads((index.HERE / "evidence.json").read_bytes()):
    raise ValueError("Evidence changed. Review the generated rows and omissions.")
