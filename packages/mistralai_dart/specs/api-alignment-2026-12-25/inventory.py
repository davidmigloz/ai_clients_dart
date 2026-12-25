"""Reproduce the December audit from the frozen source trees, without network."""
import collections
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

BASE = "b88da47511b49bc96400facaa6cac0429dcd58a9"
ROOT = "packages/mistralai_dart/"
HERE = Path(__file__).parent
archive = Path(sys.argv[1])


def frozen(name):
    return json.loads(subprocess.check_output(["git", "show", BASE + ":" + ROOT + name]))


def verify(data, expected):
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError("Unexpected input digest")
    return json.loads(data)


def changes(before, after, key=""):
    if before == after:
        return []
    if isinstance(before, dict) and isinstance(after, dict):
        return [path for k in sorted(before.keys() | after.keys())
                for path in (changes(before[k], after[k], key + "/" + k)
                             if k in before and k in after else
                             [("+" if k in after else "-") + key + "/" + k])]
    return [key]


def endpoints(doc):
    return {verb.upper() + " " + path: operation
            for path, methods in doc["paths"].items() for verb, operation in methods.items()}


def index_sdk(language, sha, directory, pattern):
    repo = archive / language
    if subprocess.check_output(["git", "-C", repo, "rev-parse", "HEAD"], text=True).strip() != sha:
        raise ValueError(language)
    result = collections.defaultdict(set)
    for f in (repo / directory).glob("*.py" if language == "python" else "*.ts"):
        for verb, path in re.findall(pattern, f.read_text(), re.S):
            if language == "ts":
                verb, path = path, verb
            result[verb + " " + path].add(f.stem)
    return result


old = frozen("specs/openapi.json")
new = verify((archive / "openapi.json").read_bytes(),
             "40eff44fd2db6a66bad868ca0274e3f2a20fc639d8c843f6d42e6c5ae446953b")
manifest = frozen(".agents/skills/openapi-mistral/config/manifest.json")["types"]
models = {v.get("schema") or k: v for k, v in manifest.items()}
symbols = set(re.findall(r"(?:class|enum|typedef) (\w+)", subprocess.check_output(
    ["git", "grep", "-hE", "(class|enum|typedef) [A-Za-z]+", BASE, "--", ROOT + "lib"], text=True)))
admin = {}
for file in subprocess.check_output(["git", "ls-tree", "-r", "--name-only", BASE,
                                     ROOT + "lib/src/resources/admin"], text=True).splitlines():
    code = subprocess.check_output(["git", "show", BASE + ":" + file], text=True)
    for method, verb, path in re.findall(
            r"Future<[^\n]+?> (\w+)\(.*?'(GET|POST|DELETE|PUT|PATCH)',\s*'(/v1/admin/[^']+)'",
            code, re.S):
        admin[verb + " " + re.sub(r"\$\{[^}]+}", "{}", path)] = (
            Path(file).stem + "." + method)

python = index_sdk("python", "b53a00c8156b802392f86d12474ba4d1b4a78f38",
                   "src/mistralai/client", r'method="([A-Z]+)",\s+path="(/[^"]+)"')
ts = index_sdk("ts", "a650fd1da77d34997799f725f46a153603fa33cd",
               "src/funcs", r'pathToFunc\(\s*"(/[^"]+)".*?method: "([A-Z]+)"')
before, after = endpoints(old), endpoints(new)
owners = collections.defaultdict(set)
ops = []
for key in sorted(before.keys() | after.keys() | python.keys() | ts.keys()):
    verb, path = key.split()
    surface = path.split("/")[2].split("#")[0]
    owner = (752 if surface in "admin billing service-accounts api-keys connectors users whoami".split()
             else 753 if surface in "triggers webhooks workflows context rag prompts observability".split()
             else 751 if surface in "watermarking chat audio client agents responses classifications moderations models fim embeddings ocr conversations".split()
             else 754)
    physical = path.split("#")[0]
    item = after.get(key, after.get(verb + " " + physical, {}))
    todo = [item]
    seen = set()
    while todo:
        for name in re.findall(r'#/components/schemas/([^"]+)', json.dumps(todo.pop())):
            if name not in seen:
                owners[name].add(owner)
                seen.add(name)
                todo.append(new["components"]["schemas"][name])
    resource = {"context": "managedSearchIndexes", "client": "realtime", "whoami": "users",
                "fine_tuning": "fineTuning", "service-accounts": "serviceAccounts",
                "api-keys": "apiKeys"}.get(surface, surface)
    if path.startswith("/v1/chat/") and not physical.endswith("completions"):
        resource = path.split("/")[-1]
    disposition = ("added" if key not in before else "changed" if before[key] != item else "check existing")
    if key not in after:
        disposition = "SDK stream variant" if item else "SDK only"
    if item.get("deprecated"):
        disposition += " (deprecated)"
    if physical.endswith("/provision-workspace"):
        resource = "groups.assignWorkspace (replacement)"
    request = list(item.get("requestBody", {}).get("content", {}))
    responses = {k: list(v.get("content", {})) for k, v in item.get("responses", {}).items()}
    if not item:
        if verb == "DELETE" or surface == "api-keys":
            responses = {"204": []}
        else:
            responses = {"201" if verb == "POST" else "200": ["application/json"]}
            if verb in ("POST", "PUT"):
                request = ["application/json"]
    if path.endswith("#stream"):
        responses["200"] = ["text/event-stream"]
    ops.append(dict(operation=key, physical=physical, issue=owner, disposition=disposition,
                    resource=admin.get(re.sub(r"\{[^}]+}", "{}", key), resource), python=sorted(python[key]), typescript=sorted(ts[key]),
                    auth="Admin x-api-key" if surface == "admin" else item.get("security", new["security"]),
                    request=request, responses=responses,
                    delta=changes(before.get(key), item) if key in before else []))

rows = []
# Look for SDK fields missing from the YAML, including unchanged models.
# Confirm wire names against TypeScript remaps and Python aliases by hand.
extras = {}
for f in (archive / "python/src/mistralai/client/models").glob("*.py"):
    for name, body in re.findall(r"^class (\w+)TypedDict\(TypedDict\):(.*?)(?=^class |\Z)",
                                 f.read_text(), re.M | re.S):
        if name not in new["components"]["schemas"]:
            continue
        props = new["components"]["schemas"][name].get("properties", {})
        if props:
            fields = set(re.findall(r"^    (\w+):", body, re.M)) - props.keys()
            if fields:
                extras[name] = sorted(fields)

first, last = [doc["components"]["schemas"] for doc in (old, new)]
for name in sorted(first.keys() | last.keys() | models.keys()):
    mapping = models.get(name, {})
    disposition = ("manifest only" if name not in first and name not in last else "retain historical" if name not in last else "add" if name not in first
                   else "compare" if first[name] != last[name] else "check existing")
    rows.append(dict(schema=name, disposition=disposition, issues=sorted(owners[name] or {754}),
                     dart=mapping.get("dart_class", name if name in symbols else None),
                     kind=mapping.get("kind", "symbol" if name in symbols else "trace manually"),
                     **({"sdk_leads": extras[name]} if name in extras else {}),
                     delta=changes(first.get(name, {}), last.get(name, {})),
                     **({"rationale": mapping.get("note")} if mapping.get("kind") == "skip" else {})))
for file, records in [("operations", ops), ("schemas", rows)]:
    result = "".join(json.dumps(row, sort_keys=True) + "\n" for row in records)
    target = HERE / (file + ".jsonl")
    if "--check" in sys.argv:
        if result != target.read_text():
            raise ValueError(file + " inventory mismatch")
    else:
        target.write_text(result)
    print(file, collections.Counter(row["disposition"] for row in records))
