"""Integration boundaries for fixture, dispatch and historical evidence."""
import json
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

TOOLKIT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLKIT))

from api_toolkit import contracts, evidence
from api_toolkit.config import ToolkitError, load_toolkit_config


class ContractSuiteTests(unittest.TestCase):
    def load(self, package="openai_dart", skill="openapi-openai"):
        config = TOOLKIT.parents[2] / "packages" / package / ".agents/skills" / skill / "config"
        self.cfg = load_toolkit_config(config)
        self.spec = json.loads(self.cfg.canonical_spec_path("main").read_text())
        self.rules = evidence.settings(self.cfg, "main")["contract_suites"]
        self.entries = {k: v for k, v in self.cfg.manifest.types.items() if v.kind == "skip"}
        self.enums = list(self.rules.get("enums", {}).get("cases", {}))

    def verify(self):
        self.coverage, errors = evidence.alternative_checks(
            self.cfg, "main", self.spec, list(self.entries.values()), True)
        self.assertFalse(errors)
        self.discovery = {"unmatched_enum_schemas": self.enums}
        return contracts.verify(self.cfg, "main", self.spec, self.coverage, self.discovery)

    def test_partition(self):
        for package, skill, linked, historical, direct, unions, enums in [
            ("openai_dart", "openapi-openai", 26, 7, 6, 6, 50),
            ("open_responses", "openapi-open-responses", 2, 0, 13, 1, 0),
        ]:
            self.load(package, skill)
            self.assertFalse(self.verify())
            for key, count in (("fixture_skips", linked), ("historical_skips", historical),
                               ("alternatives", direct), ("union_dispatch", unions)):
                self.assertEqual(len(self.coverage[key]), count)
            self.assertFalse(self.coverage["unverified_skips"])
            self.assertEqual(len(self.discovery["fixture_enum_carriers"]), enums)
            self.assertFalse(self.discovery["unmatched_enum_schemas"])

    def test_stale_rule_cannot_hide_a_choice(self):
        self.load()
        self.spec["components"]["schemas"]["RuleType"]["enum"].append("new")
        self.assertTrue(self.verify())
        self.assertIn("RuleType", self.discovery["unmatched_enum_schemas"])
        self.assertFalse(self.discovery["fixture_enum_carriers"])

    def test_historical_schema_reappears(self):
        self.load()
        self.spec["components"]["schemas"]["ChatModel"] = {"type": "string"}
        self.assertTrue(self.verify())
        self.assertIn("ChatModel", self.coverage["unverified_skips"])

    def test_edited_or_missing_fixture(self):
        self.load()
        file = self.cfg.resolve_package_path(self.rules["skips"]["file"])
        original = Path.read_text
        for text in ("", original(file).replace("toInputJson", "toJson")):
            with patch.object(Path, "read_text", lambda p: text if p == file else original(p)):
                self.assertTrue(self.verify())
                self.assertIn("AdditionalTools", self.coverage["unverified_skips"])

    def test_crossed_evidence_after_refresh(self):
        self.load()
        rule = self.rules["skips"]
        text = self.cfg.resolve_package_path(rule["file"]).read_text()
        rule["cases"]["Message"] = "TextFormat"
        rule["sha256"] = contracts.suite_digest(rule, text, self.spec["components"]["schemas"], self.entries)
        self.assertEqual([e["name"] for e in self.verify()], ["Message"])
        self.assertIn("Message", self.coverage["unverified_skips"])

    def test_removed_inherited_dispatch_fails(self):
        self.load()
        file = self.cfg.resolve_package_path(self.entries["Item"].file)
        original = Path.read_text
        text = original(file).replace("'custom_tool_call_output' => CustomToolCallOutputInputItem",
                                      "'wrong' => CustomToolCallOutputInputItem")
        with patch.object(Path, "read_text", lambda p: text if p == file else original(p)):
            self.assertIn("Item", [e["name"] for e in self.verify()])
        text = original(file).replace("_ => Item.fromJson(json)", "_ => throw FormatException()")
        with patch.object(Path, "read_text", lambda p: text if p == file else original(p)):
            self.assertIn("ItemResource", [e["name"] for e in self.verify()])

    def test_lexical_guards(self):
        self.assertFalse(contracts._cases("// test('A', () => expect(x, y));", "test"))
        with self.assertRaises(ToolkitError):
            contracts._cases("  test('A', () {});\n" * 2, "test")
        self.assertEqual(contracts._labels(
            "switch (type) {'x' || 'y' => A(), 'z' => throw FormatException()}"), {"x", "y"})
        self.assertIsNone(contracts._tag({"$ref": "#/components/schemas/A"},
                                       {"A": {"$ref": "#/components/schemas/A"}}, "type"))

    def test_fixture_cannot_be_outside_unit_tests(self):
        self.load()
        self.rules["enums"]["file"] = "test/integration/test.dart"
        with self.assertRaises(ToolkitError):
            self.verify()

    def test_missing_fixture_path(self):
        self.load()
        for kind in ("enums", "skips"):
            rule = self.rules[kind]
            original = rule.pop("file")
            with self.assertRaises(ToolkitError):
                self.verify()
            for value in (None, " ", 12):
                rule["file"] = value
                with self.assertRaises(ToolkitError):
                    self.verify()
            rule["file"] = original
