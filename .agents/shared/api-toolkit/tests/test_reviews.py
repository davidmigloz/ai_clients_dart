"""Model convention checks must fail closed when reviewed evidence changes."""
from __future__ import annotations

import json
from pathlib import Path
import sys
import tempfile
import unittest

TOOLKIT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLKIT))
from api_toolkit import operations, reviews
from api_toolkit.config import ManifestEntry, ToolkitError, load_toolkit_config


class ModelReviewTests(unittest.TestCase):
    def setUp(self):
        path = TOOLKIT.parents[2] / "packages/open_responses/.agents/skills/openapi-open-responses/config"
        self.config = load_toolkit_config(path)
        self.payload = json.loads(self.config.canonical_spec_path("main").read_text())
        self.entry = self.config.manifest.types["ErrorPayload"]
        self.item = dict(level="error", name=self.entry.key, file=self.entry.file,
                         message="Property 'type' is required in spec but nullable in Dart")
        self.review = self.config.manifest.coverage["evidence"]["main"]["reviewed_models"]
        self.group = self.review["sources"][self.entry.file]

    def classify(self, *items, full=False, selected=True):
        return reviews.classify(self.config, "main", self.payload, [self.entry] if selected else [], full, items)

    def test_scoped_reports_retain_original_finding(self):
        code, result = operations._verify_implementation(self.config, "main", "type", "ErrorPayload", None, None)
        self.assertEqual(code, 0)
        self.assertEqual(result["summary"]["reviewed"], 1)
        item, = result["reviewed_diagnostics"]
        self.assertEqual(item.pop("basis"), "error-type")
        self.assertIn("provider", item.pop("reason"))
        self.assertEqual(item.pop("tests"), self.group["tests"])
        self.assertEqual(item, self.item)
        self.assertEqual(self.classify(selected=False), ([], []))

    def test_missing_extra_duplicate_and_changed_diagnostics(self):
        for items in [
            [], [self.item, self.item],
            [dict(self.item, message="Missing property 'type'")],
            [dict(self.item, file="elsewhere.dart")],
            [self.item, dict(self.item, message="Missing toJson implementation")],
        ]:
            with self.subTest(items=items):
                errors, reviewed = self.classify(*items)
                self.assertFalse(reviewed)
                self.assertTrue(errors)
        errors, reviewed = self.classify(self.item, dict(self.item, name="Unrelated"))
        self.assertEqual([e["name"] for e in errors], ["Unrelated"])
        self.assertEqual(len(reviewed), 1)
        self.assertIsNone(reviews.rule_for("Enum value 'lost' not found in file", self.entry))

    def test_changed_schema_binding_rationale_or_missing_fixture(self):
        for change in ["schema", "binding", "reason", "missing"]:
            with self.subTest(change=change):
                self.setUp()
                if change == "schema":
                    self.payload["components"]["schemas"][self.entry.schema_name]["required"].append("extra")
                elif change == "binding":
                    self.entry.dart_class = "OtherPayload"
                elif change == "reason":
                    self.review["reasons"]["error-type"] = "unreviewed reason"
                else:
                    self.group["tests"] = ["test/unit/gone_test.dart"]
                errors, reviewed = self.classify(self.item)
                self.assertFalse(reviewed)
                self.assertIn(self.item, errors)
                self.assertEqual(len(errors), 2)

    def test_only_unit_evidence_and_known_reasons(self):
        for path in ["test/integration/live_test.dart", "test/unit/../live_test.dart", "test/unit/a.dart"]:
            self.group["tests"] = [path]
            with self.assertRaises(ToolkitError):
                self.classify(self.item)
        self.group["models"][self.entry.key]["nullable:type"] = "unknown"
        with self.assertRaisesRegex(ToolkitError, "reasons"):
            self.classify(self.item)

    def test_graph_detects_helper_fixture_and_schema_drift_through_cycles(self):
        with tempfile.TemporaryDirectory() as temp:
            root = self.config.package_root = Path(temp).resolve()
            data = {
                self.entry.file: "part 'child.dart';",
                "lib/src/models/response/child.dart": "part of 'error_payload.dart';",
                "test/unit/x_test.dart": "import 'helpers.dart';",
                "test/unit/helpers.dart": "void helper() {}",
            }
            for name, source in data.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(source)
            self.group["tests"] = ["test/unit/x_test.dart"]
            schemas = self.payload["components"]["schemas"]
            schemas["Child"] = {"$ref": "#/components/schemas/ErrorPayload"}
            schemas["ErrorPayload"] = {"$ref": "#/components/schemas/Child"}
            self.group["sha256"] = reviews.ReviewInputs(self.config, self.payload).digest(
                self.entry.file, self.group, self.review["reasons"], self.config.manifest.types)
            self.assertFalse(self.classify(self.item)[0])
            for name, source in data.items():
                (root / name).write_text(source + "// edit")
                self.assertFalse(self.classify(self.item)[1], name)
                (root / name).write_text(source)
            schemas["Child"]["type"] = "object"
            self.assertFalse(self.classify(self.item)[1])

    def test_nullable_object_ref_nested_allof_and_required_only_clause(self):
        root = {"$ref": "#/components/schemas/Root"}
        leaf = {"type": "object", "properties": {"code": {"type": "string"}}, "required": ["code"]}
        ref = {"$ref": "#/components/schemas/Leaf"}
        for keyword in ["anyOf", "oneOf"]:
            schemas = {
                "Leaf": {keyword: [{"type": "null"}, leaf]},
                "Root": {"allOf": [root, {"required": ["error"]}, {"allOf": [
                    {"properties": {"error": ref, "strict": {**ref, "type": "object"}}}]}]},
            }
            data = {"components": {"schemas": schemas}}
            info = operations._openapi_property_info(data, "Root")
            self.assertTrue(info["error"]["nullable"])
            self.assertTrue(info["error"]["required"])
            self.assertFalse(info["strict"]["nullable"])
            self.assertTrue(operations._openapi_property_info(data, "Leaf")["code"]["required"])
            schemas["Leaf"][keyword].append({"type": "string"})
            self.assertFalse(operations._openapi_property_info(data, "Leaf"))

    def test_generative_decoder_needs_matching_wire_key(self):
        s = """class Audit {
  Audit.fromJson(super.json)
    : keyCreated = read(json, 'key.created', context),
      userId = json['user_id'];
  // other = json['other'];
}"""
        self.assertEqual(operations._decoder_initializers(s, "Audit"),
                         {"keyCreated": "key.created", "userId": "user_id"})
        self.assertFalse(operations._decoder_initializers(s, "Other"))

    def test_local_encoder_callback_cannot_come_from_neighbor(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "model.dart"
            entry = ManifestEntry("Data", "main", "object", "Data", path.name)
            body = """class Data {
  Map<String, Object?> toJson() => responsesWireJson(this, _wire);
  Map<String, Object?> _wire() => {'id': id};
}
class Other { Map<String, Object?> _wire() => {'id': id}; }"""
            for source, expected in [(body, False), (body.replace("{'id': id}", "{}", 1), True),
                                     (body.replace("{'id': id}", "{/* id */}", 1), True),
                                     (body.replace("'id': id", "'other': id", 1), True),
                                     (body.replace("'id': id", "'other': {'id': id}", 1), True),
                                     (body.replace("'id': id", "'x' 'id': id", 1), True),
                                     (body.replace("'id': id", "'x': id == 'a' ? 'id' : id", 1), True),
                                     (body.replace("'id': id", "if (check(id)) 'id': id", 1), False),
                                     (body.replace("this, _wire", "this, _other"), True)]:
                path.write_text(source)
                issues = operations._check_field_methods(entry, path, {"id"}, set())
                self.assertEqual(any("toJson" in item["message"] for item in issues), expected)

    def test_changed_selection_keeps_nested_constraints_required_and_constants(self):
        def spec(node):
            return {"components": {"schemas": {"Value": node}}}

        for before, after in [
            ({"const": "a"}, {"const": "b"}),
            ({"required": ["old"]}, {"required": []}),
            ({"properties": {"a": {"type": "integer"}}}, {"properties": {"a": {"type": "string"}}}),
            ({"anyOf": [{"type": "object"}]}, {"anyOf": [{"type": "object", "required": ["name"]}]}),
        ]:
            with self.subTest(before=before):
                diff = operations._compare_openapi(spec(before), spec(after))
                self.assertEqual(operations._changed_type_names(self.config, diff), ["Value"])
        empty = operations._compare_openapi(spec({}), spec({"description": "help"}))
        self.assertFalse(operations._changed_type_names(self.config, empty))
