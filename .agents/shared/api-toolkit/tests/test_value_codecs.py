"""Mutation tests for the two clients' non-DTO representations."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

TOOLKIT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLKIT))

from api_toolkit import branches, operations
from api_toolkit.config import load_toolkit_config


def openai():
    return load_toolkit_config(
        TOOLKIT.parents[2] / "packages/openai_dart/.agents/skills/openapi-openai/config"
    )


class ValueTests(unittest.TestCase):
    def test_internal_helpers_are_private_and_path_specific(self):
        config = openai()
        with tempfile.TemporaryDirectory() as temp:
            config.package_root = Path(temp).resolve()
            barrel = config.package_root / "lib/sdk.dart"
            relative = "lib/src/models/private/helper.dart"
            helper = config.package_root / relative
            helper.parent.mkdir(parents=True)
            helper.write_text("class Snapshot {}")
            public = helper.parent.parent / "helper.dart"
            public.write_text("class Public {}")
            config.package.internal_models = {relative: ["Snapshot"]}
            barrel.write_text("// export 'src/models/helper.dart';")
            self.assertEqual(operations._verify_exports(config)[1]["missing_exports"],
                             ["lib/src/models/helper.dart"])
            barrel.write_text('export "src/models/helper.dart";')
            self.assertEqual(operations._verify_exports(config)[0], 0)
            for source in (
                "export 'package:openai_dart/src/models/private/helper.dart';",
                'export "private/helper.dart" show Snapshot;',
                "export'private/helper.dart';",
                "export/*comment*/'private/' 'helper.dart';",
                "export 'private/' 'helper.dart';",
                "export 'private/%68elper.dart';",
                "export 'stub.dart' if (dart.library.io) 'private/helper.dart';",
            ):
                public.write_text(source)
                self.assertIn("exported", operations._verify_exports(config)[1]["issues"][0]["message"])
            public.write_text(
                "export 'stub.dart' if (dart.library.io == 'private/helper.dart') 'other.dart';"
            )
            self.assertEqual(operations._verify_exports(config)[0], 0)
            helper.write_text("class Snapshot {} class Surprise {}")
            self.assertEqual(operations._verify_exports(config)[0], 1)
            helper.unlink()
            self.assertEqual(operations._verify_exports(config)[0], 1)

    def test_session_and_persisted_references_do_not_collide(self):
        types = openai().manifest.types
        for entries in (types.values(), reversed(types.values())):
            refs = operations._sealed_parent_reference_map(entries)
            self.assertEqual(refs[types["AgentToolResourceMcp"].parent].dart_class, "AgentSessionToolResource")
            self.assertEqual(refs[types["PersistedAgentToolResourceMcp"].parent].dart_class,
                             "AgentToolResource")

    def test_branch_and_registry(self):
        config = openai()
        schemas = json.loads(config.canonical_spec_path("main").read_text())
        selected = [config.manifest.types[name] for name in (
            "LiveEasyInputMessageContentValueBranch0", "LiveInputFidelity",
        )]
        source = config.resolve_package_path(selected[0].file).read_text()
        # Isolate these declarations to avoid relying on unrelated file literals.
        parent = config.manifest.types[selected[0].parent].dart_class

        def declaration(name):
            start = source.index("class " + name)
            return source[start:source.index("\n}", start)+2]

        sample = "\n".join([declaration(parent), *(declaration(e.dart_class) for e in selected)])
        sample += """
const Map<String, dynamic> _inputSchemas = {
  'InputFidelity': {'enum': ['high', 'low'], 'type': 'string'},
};
"""
        with tempfile.TemporaryDirectory() as temp:
            config.package_root = Path(temp).resolve()
            file = config.resolve_package_path(selected[0].file)
            file.parent.mkdir(parents=True)

            def verify(text):
                file.write_text(text)
                return branches.verify(config, "main", schemas, selected, False)

            self.assertEqual(len(verify(sample)[0]), 2)
            for old, new in [
                ("'low'", "'lower' /* 'low' */"),
                ("'InputFidelity', rawValue", "'Wrong', rawValue"),
                ("'string'", "'integer'"),
                ("extends LiveEasyInputMessageContentValue", "extends Other"),
                ("final Object? rawValue;", "Object? rawValue;"),
                ("value = liveUnset", "value = null"),
                ("'InputFidelity':", "if (false) 'InputFidelity':"),
                ("validate();", "/* validate(); */"),
                ("=> rawValue;", "=> null;"),
                ("identical(value, liveUnset)", "true"),
                ("return LiveEasyInputMessageContentValueBranch0.fromJson",
                 "return Other.fromJson"),
            ]:
                with self.subTest(change=old):
                    self.assertIn(old, sample)
                    self.assertTrue(verify(sample.replace(old, new))[1])
            rules = config.manifest.coverage["evidence"]["main"]["value_branches"]
            for path in ["oneOf/99", "properties/content/oneOf/1", "properties/content"]:
                rules[selected[0].key] = path
                self.assertTrue(verify(sample)[1])

    def test_preserve_constraints_and_property_names(self):
        expected = {"properties": {"title": {"enum": ["fixed"]}}, "maxProperties": 2}
        raw = {"properties": {"title": {"const": "fixed", "description": "note"}},
               "maxProperties": 2, "title": "Object"}
        self.assertEqual(branches._shape(raw), expected)
        with self.assertRaises(ValueError):
            branches._shape({"properties": {"any": True}})
