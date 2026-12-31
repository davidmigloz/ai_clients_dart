"""Contract checks use canonical inputs and mutate copies only."""
import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

TOOLKIT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLKIT))

from api_toolkit import evidence, operations
from api_toolkit.config import ToolkitError, load_toolkit_config


def package(name, skill):
    root = TOOLKIT.parents[2] / "packages" / name
    return load_toolkit_config(root / ".agents/skills" / skill / "config")


def mistral():
    return package("mistralai_dart", "openapi-mistral")


def ollama():
    return package("ollama_dart", "openapi-ollama")


class EvidenceTests(unittest.TestCase):
    def isolated(self, config, *files):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name).resolve()
        for file in files:
            (root / file).parent.mkdir(exist_ok=True, parents=True)
            shutil.copyfile(config.resolve_package_path(file), root / file)
        config.package_root = root
        return root

    def test_only_emitted_key_mutated(self):
        for owner, key in [
            ("EmbedRequest", "runner"),
            ("ModelOptions", "draft_num_predict"),
            ("OpenAISpeechRequest", "voice"),
            ("Thinking", "default"),
            ("EmbedInputMultimodal", "audio"),
            ("ToolCall", "index"),
        ]:
            with self.subTest(owner=owner):
                config = ollama()
                entry = config.manifest.types[owner]
                root = self.isolated(config, entry.file, "test/unit/resources/native_contract_test.dart")
                file = root / entry.file
                source = file.read_text()
                self.assertEqual(source.count(f"'{key}':"), 1)
                file.write_text(source.replace(f"'{key}':", f"/* '{key}': */ 'wrong_key':"))
                code, result = operations._verify_implementation(config, "main", "type", owner, None, None)
                self.assertEqual(code, 1)
                errors = [item["message"] for item in result["issues"] if item["level"] == "error"]
                self.assertTrue(any(f"missing write evidence for '{key}'" in msg for msg in errors), errors)
                self.assertFalse(any("missing read" in msg for msg in errors))

    def test_direction_and_unsupported_configuration(self):
        config = ollama()
        entry = config.manifest.types["EmbedRequest"]
        rule = evidence.settings(config, "main")["fields"]
        rule["EmbedRequest"] = "read"
        result, errors = evidence.field_checks(config, "main", [entry], False, set())
        self.assertFalse(errors)
        self.assertNotIn("write", result["checked"][entry.key]["fields"]["runner"])
        self.assertFalse(result["wire_tests_executed"])
        del rule[entry.key]
        result, _ = evidence.field_checks(config, "main", [entry], False, set())
        self.assertIn("runner", result["unsupported_properties"][entry.key])
        rule[entry.key] = "typo"
        with self.assertRaises(ToolkitError):
            evidence.field_checks(config, "main", [entry], False, set())

    def test_codec_boundary(self):
        declaration = evidence.Declaration("""
        class A {
          factory A.fromJson(Map json) => A(json['input']);
          Map toJson() => {'output': 'input'}; // 'input': dummy
          Map other() => {'input': 1};
        }
        class B { Map toJson() => {'input': 1}; }
        """, "A")
        self.assertEqual(evidence.codec_keys(declaration, "read"), {"input"})
        self.assertEqual(evidence.codec_keys(declaration, "write"), {"output"})

    def test_admin_requires_every_operation(self):
        config = mistral()
        spec = json.loads(config.canonical_spec_path("main").read_text())
        gaps, result = operations._coverage_gaps(config, spec, "main")
        self.assertFalse(gaps)
        self.assertEqual(len(result["method_routes"]), 66)
        self.assertNotIn("POST /v1/admin/user-groups/provision-workspace", result["method_routes"])
        overrides = evidence.settings(config, "main")["operations"]
        get, post = "GET /v1/admin/api-keys", "POST /v1/admin/api-keys"
        overrides[get], overrides[post] = overrides[post], overrides[get]
        gaps, _ = operations._coverage_gaps(config, spec, "main")
        self.assertEqual({gap["resource"] for gap in gaps}, {get, post})
        del overrides[get]
        gaps, _ = operations._coverage_gaps(config, spec, "main")
        self.assertEqual({gap["resource"] for gap in gaps}, {get, post})
        gaps, _ = operations._coverage_gaps(config, spec, "main", resource_filter=set())
        self.assertFalse(gaps)

    def test_nested_split_and_method_local_routes(self):
        config = mistral()
        root = self.isolated(config)
        directory = root / config.package.resources_dir
        directory.mkdir(parents=True)
        client = root / config.package.barrel_file
        client.write_text("class Client { late final Child nested; } class Child { Api get api => Api(); }")
        file = directory / "shared_resource.dart"
        source = """
          class Api {
            Future<void> one() => send('GET', '/one');
            Future<void> two() => send('POST', '/two');
            Future<void> other() => send('POST', '/one');
          }"""
        file.write_text(source)
        rule = evidence.settings(config, "main")
        shared = ["Client.nested.api.one", "Client.nested.api.two"]
        rule.update(dispatch={}, resources={"one": shared, "two": shared}, operations={"POST /one": "Client.nested.api.other"})
        spec = {"paths": {"/one": {"get": {}, "post": {}}, "/two": {"post": {}}}}
        gaps, result = operations._coverage_gaps(config, spec, "main")
        self.assertFalse(gaps)
        self.assertEqual(result["method_routes"]["POST /two"], [shared[1]])
        for mutation in ["", "/*" + source + "*/", source.replace("one()", "_one()"),
                         source.replace("'/one'", "'/two'"), source.replace("GET", "DELETE")]:
            file.write_text(mutation)
            gaps, _ = operations._coverage_gaps(config, spec, "main")
            self.assertTrue(gaps, mutation)
        file.write_text(source)
        client.write_text("class Client {}")
        self.assertTrue(operations._coverage_gaps(config, spec, "main")[0])

    def test_alternatives_are_separate_and_bound(self):
        config = mistral()
        rules = evidence.settings(config, "main")["alternatives"]
        spec = json.loads(config.canonical_spec_path("main").read_text())
        entries = list(config.manifest.types.values())

        def check():
            return evidence.alternative_checks(config, "main", spec, entries, True)

        result, errors = check()
        self.assertFalse(errors)
        self.assertEqual(result["alternative_count"], 73)
        self.assertEqual(len(result["unverified_skips"]), 214)
        self.assertEqual(result["alternatives"]["FeedResultGetLog"]["replacement"], "FeedResult")
        self.assertEqual(result["alternatives"]["FeedResultGetSpan"]["replacement"], "FeedResult")
        rule = rules["FeedResult"]
        rule["schemas"].append("MCPServerCard")
        with self.assertRaises(ToolkitError):
            check()
        rule["schemas"].pop()
        rule["schemas"][0], rules["Connector"]["schemas"][0] = (
            rules["Connector"]["schemas"][0], rule["schemas"][0])
        self.assertEqual(len(check()[1]), 2)

    def test_missing_fixture_schema_drift_and_missing_decoder(self):
        config = ollama()
        spec = json.loads(config.canonical_spec_path("main").read_text())
        rule = evidence.settings(config, "main")["alternatives"]["ModelOptions"]
        root = self.isolated(config, rule["file"], rule["fixture"]["file"])
        entries = [config.manifest.types["ModelOptions"]]

        def check():
            return evidence.alternative_checks(config, "main", spec, entries, False)

        self.assertFalse(check()[1])
        file = root / rule["file"]
        file.write_text(file.read_text().replace("json['draft_num_predict']", "json['wrong']"))
        self.assertIn("Missing read", check()[1][0]["message"])
        (root / rule["fixture"]["file"]).unlink()
        spec["components"]["schemas"]["ModelOptions"]["required"] = ["new"]
        result, errors = check()
        self.assertEqual(len(errors), 3)
        self.assertFalse(result["alternatives"])

    def test_global_reference_audit(self):
        config = ollama()
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "ollama"
            path.mkdir()
            methods = list(evidence.settings(config, "main")["global_methods"]) + ["missing"]
            (path / "_client.py").write_text("class Client:\n" + "".join(
                f"    def {name}(self): pass\n" for name in methods))
            (path / "_types.py").write_text("class ModelOptions: pass\n")
            with patch.object(operations, "_download_reference_repo", return_value=(Path(temp), Path(temp))):
                result = operations._run_reference_audit(config, "main")
        self.assertEqual(result["mode"], "global")
        self.assertEqual(result["reference_method_count"], 18)
        self.assertEqual(result["reference_resource_count"], 0)
        self.assertEqual(result["warning_count"], 1)
        self.assertEqual(result["missing_methods"], [{"resource": "*", "methods": ["missing"]}])
        self.assertEqual(result["method_evidence"]["mapped"]["web_fetch"], "OllamaClient.web.fetch")
        self.assertIn("embeddings", result["method_evidence"]["superseded"])

    def test_global_wrong_resource_and_stale_target(self):
        config = ollama()
        rules = evidence.settings(config, "main")["global_methods"]
        rules["generate"] = "OllamaClient.models.generate"
        report, missing = evidence.global_checks(config, "main", set(rules) - {"close"}, {"generate"})
        self.assertEqual(missing, ["generate"])
        self.assertEqual(report["stale"], ["close"])

    def test_fileless_manifest_skips_do_not_crash_audit(self):
        config = package("chromadb", "openapi-chromadb")
        data = json.loads(config.canonical_spec_path("main").read_text())
        result = operations._run_schema_audit(config, "main", data, scope="all", schema_filter=None,
                                              include_excluded=True)
        row, = [v for v in result["schemas"] if v["schema_name"] == "SearchRequestPayload"]
        self.assertEqual(row["manifest_kind"], "skip")
        self.assertEqual(row["status"], "unmatched")
        self.assertIsNone(row["file"])

    def test_openai_split_overrides_and_schema_closure(self):
        config = package("openai_dart", "openapi-openai")
        spec = json.loads(config.canonical_spec_path("main").read_text())
        inventory = operations._schema_inventory(spec, config.manifest.types.values())
        self.assertEqual(len(inventory["unmapped"]), 369)
        self.assertEqual(len(inventory["nested_only"]), 649)
        self.assertEqual(inventory["bound_count"], 1664)
        for key in ("CustomToolChatCompletions", "ChatCompletionMessageToolCall",
                    "ChatCompletionMessageCustomToolCall", "ChatCompletionMessageToolCallChunk"):
            self.assertIn(key, config.manifest.types)
            self.assertNotIn(key, inventory["nested_only"])
        self.assertNotIn("BetaHybridSearchOptions", inventory["nested_only"])
        self.assertNotIn("BetaMessageStatus", inventory["nested_only"])
        self.assertIn("Tool", inventory["nested_only"])
        self.assertNotIn("ReplayTool", inventory["nested_only"])
        self.assertNotIn("BetaSearchContentType", inventory["nested_only"])
        gaps, result = operations._coverage_gaps(config, spec, "main")
        self.assertFalse(gaps)
        self.assertEqual(len(result["method_routes"]), 20)
        rules = evidence.settings(config, "main")["operations"]
        for operation, method in [
            ("GET /projects/{project_id}/roles", "OpenAIAdminClient.organization.projects.userRoles.list"),
            ("POST /webhook_endpoints/{webhook_endpoint_id}/test", "OpenAIClient.webhooks.rotateSecret"),
        ]:
            rules[operation] = method
        gaps, _ = operations._coverage_gaps(config, spec, "main")
        self.assertEqual(len(gaps), 2)

    def test_chroma_qualified_global_aliases(self):
        config = package("chromadb", "openapi-chromadb")
        report, missing = evidence.global_checks(config, "main", {
            "get_version", "get_user_identity", "heartbeat", "reset", "create_collection", "missing"
        }, {"create_collection"})
        self.assertEqual(missing, ["missing"])
        self.assertEqual(report["direct"], ["create_collection"])
        self.assertEqual(report["mapped"]["get_version"], "ChromaClient.health.version")

    def test_changed_selection_does_not_inherit_unrelated_failures(self):
        config = ollama()
        rules = evidence.settings(config, "main")["fields"]
        rules["EmbedRequest"] = {"direction": "write", "keys": ["deliberately_wrong"]}
        spec = json.loads(config.canonical_spec_path("main").read_text())
        diff = operations._compare_openapi(spec, spec)
        args = (config, "main", "changed", None, None, None)
        code, result = operations._verify_implementation(*args, spec_payload=spec, diff=diff)
        self.assertEqual(code, 0)
        self.assertFalse(result["field_evidence"]["checked"])
        diff["schemas"]["added"] = [{"name": "EmbedRequest"}]
        code, result = operations._verify_implementation(*args, spec_payload=spec, diff=diff)
        self.assertEqual(code, 1)
        self.assertEqual(list(result["field_evidence"]["checked"]), ["EmbedRequest"])

    def test_grouped_lazy_modules_and_generated_wrappers(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            sdk = root / "sdk"
            sdk.mkdir()
            (sdk / "client.py").write_text(
                "class Client:\n    mapping = {'api': ('sdk.wrapper', 'Wrapper')}\n")
            (sdk / "wrapper.py").write_text(
                "from .generated import Generated as Base\n"
                "class Wrapper(Base):\n    def create(self): pass\n")
            (sdk / "generated.py").write_text("class Generated:\n    def get(self): pass\n")
            (root / "unrelated.py").write_text("class Wrapper:\n    def wrong(self): pass\n")
            options = operations.ReferenceSymbolConfig(adapter="python_client_members",
                path="sdk/client.py", class_name="Client", member_map_name="mapping")
            methods, errors = operations._reference_resources_from_client_members(
                root, options, operations._python_class_index(root))
            self.assertFalse(errors)
            self.assertEqual(methods, {"api": {"create", "get"}})

    def test_fragmented_keys_and_nested_callbacks_do_not_supply_evidence(self):
        declaration = evidence.Declaration("""
        class A {
          factory A.fromJson(Map json) => A(json['voice' /* gap */ '_wrong']);
          Map toJson() {
            Map unused() { return {'voice': 1}; }
            final staged = () => {'voice': 1};
            return {
              'voice' '_wrong': 'bad',
              'other': [1].map((e) => {'voice': e}).toList()
            };
          }
        }
        """, "A")
        self.assertEqual(evidence.codec_keys(declaration, "read"), set())
        self.assertEqual(evidence.codec_keys(declaration, "write"), {"other"})
        self.assertFalse(list(evidence._routes("=> send('BAD' 'GET', '/one');", declaration, [])))

    def test_decoy_calls_and_wrong_segment_helpers(self):
        source = """
          class Api {
            static const root = '/items';
            String segment(String id) { return '$root/${Uri.encodeComponent(id)}'; }
            Future load(String itemId) async {
              final path = segment(itemId);
              final result = await send('GET', path);
              return result;
            }
          }
        """
        def routes(code):
            declaration = evidence.Declaration(code, "Api")
            return set(evidence._routes(declaration.method("load"), declaration, ["send"]))

        self.assertEqual(routes(source), {"GET /items/{item_id}"})
        wrong = source.replace("'GET'", "'DELETE'")
        for bad in [
            source.replace("encodeComponent(id)", "encodeComponent(root)"),
            source.replace("final path = segment(itemId);", "var path = segment(itemId); path = '/wrong';"),
            source.replace("root = '/items'", "root = '/items/{item_id}'")
                  .replace("final path = segment(itemId);", "").replace("send('GET', path)", "send('GET', root)"),
            source.replace("segment(itemId)", "'/items/{item_id}'"),
            wrong.replace("final result", "Future log() => send('GET', path); final result"),
            wrong.replace("final result", "await debugCall('GET', path); final result"),
            source.replace("final path = segment(itemId);", "const root = '/wrong';")
                  .replace("send('GET', path)", "send('GET', root)"),
        ]:
            self.assertNotIn("GET /items/{item_id}", routes(bad))

    def test_owner_alias_inherits_exclusions_without_contradictory_reports(self):
        config = package("openai_dart", "openapi-openai")
        entries = [config.manifest.types[name] for name in ("CreateEmbeddingResponse", "ChatModel")]
        report, errors = evidence.field_checks(config, "main", entries, False, {"CreateEmbeddingResponse"})
        self.assertFalse(errors)
        self.assertTrue(report["checked"]["EmbeddingResponse"]["fields"]["usage"]["read"])
        self.assertNotIn("CreateEmbeddingResponse", report["unsupported_properties"])
        self.assertIn("ChatModel", report["unchecked_schema_less"])

    def test_alternative_rejects_reuse_and_removed_schema(self):
        config = mistral()
        entries = list(config.manifest.types.values())
        spec = json.loads(config.canonical_spec_path("main").read_text())
        rules = evidence.settings(config, "main")["alternatives"]
        rule = rules["ToolExecutionConfiguration"]
        rule["fixture"] = rules["Connector"]["fixture"]
        rule["sha256"] = evidence.alternative_digest(
            "ToolExecutionConfiguration", rule, config.manifest.types, spec["components"]["schemas"])
        with self.assertRaisesRegex(ToolkitError, "Reused fixture"):
            evidence.alternative_checks(config, "main", spec, entries, True)
        entry = config.manifest.types["MCPServerCard"]
        entry.parent = "wrong"
        _, issues = evidence.alternative_checks(config, "main", spec, [entry], False)
        self.assertIn("Stale", issues[0]["message"])
        del spec["components"]["schemas"]["MCPServerCard"]
        _, issues = evidence.alternative_checks(config, "main", spec, [entry], False)
        self.assertIn("Missing schema", issues[0]["message"])
