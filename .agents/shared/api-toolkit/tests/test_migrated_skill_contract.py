from __future__ import annotations

from hashlib import sha256
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
TOOLKIT_ROOT = ROOT / ".agents" / "shared" / "api-toolkit"

if str(TOOLKIT_ROOT) not in sys.path:
    sys.path.insert(0, str(TOOLKIT_ROOT))

from api_toolkit.config import load_toolkit_config
from api_toolkit.operations import command_describe, command_verify


CONFIG_DIRS = [
    ROOT / "packages" / "anthropic_sdk_dart" / ".agents" / "skills" / "openapi-anthropic" / "config",
    ROOT / "packages" / "chromadb" / ".agents" / "skills" / "openapi-chromadb" / "config",
    ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "openapi-googleai" / "config",
    ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "websocket-googleai" / "config",
    ROOT / "packages" / "mistralai_dart" / ".agents" / "skills" / "openapi-mistral" / "config",
    ROOT / "packages" / "ollama_dart" / ".agents" / "skills" / "openapi-ollama" / "config",
    ROOT / "packages" / "open_responses" / ".agents" / "skills" / "openapi-open-responses" / "config",
    ROOT / "packages" / "openai_dart" / ".agents" / "skills" / "openapi-openai" / "config",
]

BANNED_REFERENCES = [
    ".claude",
    ".agents/shared/openapi-toolkit",
    ".agents/shared/websocket-toolkit",
    "verify_model_properties.py",
    "verify_schema_deep.py",
    "generate_model.py",
    "generate_enum.py",
    "generate_message.py",
    "generate_config.py",
]

DEAD_SPEC_KEYS = {
    "discovery_patterns",
    "discovery_names",
    "message_types",
}


FIXTURES = Path(__file__).with_name("fixtures")
EXPECTED_SKIPS = json.loads((FIXTURES / "manifest_skips.json").read_text())
# Independently pin every reviewed diagnostic and its disposition. The
# package rules are human-readable. These fingerprints never feed the CLI.
REVIEWED = {
    "openai_dart/openapi-openai": [1444, "ebdafad61a29943d34d906cb556c3cd2eb8f82ddf7d04f67631e0a3c2a7c9710"],
    "open_responses/openapi-open-responses": [1, "931c2b69ae6bc278a9b119886528210324600b9498c8a0ba86790348ff8e6198"],
    "mistralai_dart/openapi-mistral": [2, "34f5bb5cda006e1ea3b4c903b8a37688b68273a44cb88a960de66413c03db48d"],
}
ADVISORIES = {
    ("openai_dart/openapi-openai", "implementation"): (909, "dc0f8058f6c3a5e2f182ab937068da063221e2574a97871f34b1275ed87a9a41"),
    ("openai_dart/openapi-openai", "consistency"): (138, "35daf8e9564da2a7c386d15e96c4730aef5dc0db46d6ee236324a92b06db1713"),
    ("open_responses/openapi-open-responses", "implementation"): (22, "471d540196c9e09ec36a07fe5df46057bab0957a9dc5336b612e00c234231b0a"),
    ("open_responses/openapi-open-responses", "consistency"): (3, "3ddfce962ce881c764b6f0cba10cdbcca7d36a528a71baf074afe7c99446faef"),
}
OPENAI_INTERNAL_MODELS = [
    "lib/src/models/admin/admin_json.dart",
    "lib/src/models/audio/audio_json_helpers.dart",
    "lib/src/models/audio/audio_upload_helpers.dart",
    "lib/src/models/audio/file_audio_json_helpers.dart",
    "lib/src/models/chat/chat_response_metadata.dart",
    "lib/src/models/containers/container_json_helpers.dart",
    "lib/src/models/decisions/decision_helpers.dart",
    "lib/src/models/images/image_json_helpers.dart",
    "lib/src/models/responses/items/shell_call_helpers.dart",
    "lib/src/models/responses/items/tool_search_item_helpers.dart",
    "lib/src/models/responses/responses_wire_data.dart",
    "lib/src/models/responses/websocket/websocket_json_helpers.dart",
]


EXPECTED_DOC_EXCLUSIONS = {
    "anthropic_sdk_dart/openapi-anthropic": {
        "excluded_resources": ["base_resource", "message_batches_resource", "streaming_resource"],
        "excluded_from_examples": [],
    },
    "chromadb/openapi-chromadb": {
        "excluded_resources": ["base_resource"],
        "excluded_from_examples": [],
    },
    "googleai_dart/openapi-googleai": {
        "excluded_resources": [
            "base_resource",
            "documents_resource",
            "generated_files_resource",
            "operations_resource",
            "permissions_resource",
            "resource_base",
            "streaming",
        ],
        "excluded_from_examples": [],
    },
    "googleai_dart/websocket-googleai": {
        "excluded_resources": ["base_resource", "resource_base"],
        "excluded_from_examples": [],
    },
    "mistralai_dart/openapi-mistral": {
        "excluded_resources": ["base_resource", "platform_resource", "streaming_resource"],
        "excluded_from_examples": [],
    },
    "ollama_dart/openapi-ollama": {
        "excluded_resources": ["base_resource", "streaming"],
        "excluded_from_examples": [],
    },
    "open_responses/openapi-open-responses": {
        "excluded_resources": ["base_resource", "streaming"],
        "excluded_from_examples": [],
    },
    "openai_dart/openapi-openai": {
        "excluded_resources": [
            "assistants",
            "base_resource",
            "beta",
            "messages",
            "runs",
            "streaming",
            "threads",
        ],
        "excluded_from_examples": [],
    },
}


def _diagnostic_path(path: str | None) -> str | None:
    # Preserve case and the entire relative path, including any parent segments.
    return None if path is None else path.replace("\\", "/")


def _config_label(config_dir: Path) -> str:
    rel = config_dir.relative_to(ROOT / "packages")
    return f"{rel.parts[0]}/{rel.parts[3]}"


class MigratedSkillContractTests(unittest.TestCase):
    def test_migrated_configs_use_four_file_contract(self) -> None:
        expected = {"documentation.json", "manifest.json", "package.json", "specs.json"}
        for config_dir in CONFIG_DIRS:
            self.assertTrue(config_dir.exists(), msg=f"Missing config dir: {config_dir}")
            files = {path.name for path in config_dir.iterdir() if path.is_file()}
            self.assertEqual(files, expected, msg=f"Unexpected config files in {config_dir}")

    def test_all_real_configs_load_under_new_toolkit(self) -> None:
        for config_dir in CONFIG_DIRS:
            config = load_toolkit_config(config_dir)
            self.assertIn(config.manifest.surface, {"openapi", "websocket"})
            self.assertEqual(config.config_dir, config_dir.resolve())
            self.assertGreaterEqual(len(config.specs), 1)

    def test_all_manifest_paths_are_package_root_relative(self) -> None:
        for config_dir in CONFIG_DIRS:
            manifest = load_toolkit_config(config_dir).manifest
            for entry in manifest.types.values():
                if entry.file is None:
                    continue
                self.assertFalse(
                    entry.file.startswith("packages/"),
                    msg=f"{config_dir}: manifest path must be package-root-relative for {entry.key}",
                )

    def test_no_real_specs_json_contains_dead_legacy_keys(self) -> None:
        for config_dir in CONFIG_DIRS:
            raw = (config_dir / "specs.json").read_text()
            for key in DEAD_SPEC_KEYS:
                self.assertNotIn(f'"{key}"', raw, msg=f"{config_dir}: unexpected legacy key {key}")
            if config_dir.name == "config" and "websocket-googleai" in str(config_dir):
                specs = load_toolkit_config(config_dir)
                self.assertTrue(specs.specs["live"].websocket_endpoints)
                self.assertIn("experimental", command_describe(type("Args", (), {"config_dir": config_dir, "spec_name": "live", "type_name": None})())[1]["selected_spec"])

    def test_openapi_googleai_contains_main_and_interactions_entries(self) -> None:
        config_dir = ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "openapi-googleai" / "config"
        config = load_toolkit_config(config_dir)
        specs = {entry.spec for entry in config.manifest.types.values()}
        self.assertIn("main", specs)
        self.assertIn("interactions", specs)
        self.assertIn("interactions:Tool", config.manifest.types)

    def test_describe_filters_real_interactions_entries(self) -> None:
        config_dir = ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "openapi-googleai" / "config"
        _, payload = command_describe(type("Args", (), {"config_dir": config_dir, "spec_name": "interactions", "type_name": None})())
        self.assertTrue(payload["types"])
        self.assertTrue(all(item["spec"] == "interactions" for item in payload["types"].values()))

    def test_openai_uses_remote_openapi_source(self) -> None:
        config_dir = ROOT / "packages" / "openai_dart" / ".agents" / "skills" / "openapi-openai" / "config"
        config = load_toolkit_config(config_dir)
        _, spec = config.get_spec("main")
        self.assertEqual(spec.fetch_mode, "remote")
        metadata = json.loads((config.package_root / "specs/spec_metadata.json").read_text())["specs"]["main"]
        revision = metadata["source_commit"]
        self.assertRegex(revision, r"^[0-9a-f]{40}$")
        self.assertEqual(spec.url, f"https://raw.githubusercontent.com/openai/openai-openapi/{revision}/openapi.json")
        self.assertEqual(spec.url, metadata["source_url"])
        raw = json.loads((config_dir / "specs.json").read_text())["specs"]["main"]
        python_ref = raw["audit"]["reference_impl"]["ref"]
        self.assertRegex(python_ref, r"^[0-9a-f]{40}$")
        self.assertEqual(python_ref, metadata["verified_sdks"]["python"]["commit"])
        import hashlib
        digest = hashlib.sha256(config.canonical_spec_path("main").read_bytes()).hexdigest()
        self.assertEqual(digest, metadata["canonical_sha256"])
        self.assertEqual(config.preflight, {})

    def test_anthropic_stages_hash_pinned_local_snapshot(self) -> None:
        config_dir = ROOT / "packages" / "anthropic_sdk_dart" / ".agents" / "skills" / "openapi-anthropic" / "config"
        config = load_toolkit_config(config_dir)
        spec_name, spec = config.get_spec("main")
        raw = json.loads((config_dir / "specs.json").read_text())["specs"][spec_name]
        canonical = config.canonical_spec_path(spec_name)
        self.assertEqual(spec.fetch_mode, "local_file")
        self.assertEqual(spec.source_file, "specs/openapi.yaml")
        self.assertEqual(config.resolve_package_path(spec.source_file), canonical)
        self.assertEqual(config.preflight, {})
        self.assertEqual(sha256(canonical.read_bytes()).hexdigest(), raw["pinned_hash"])
        metadata = json.loads((canonical.parent / "spec_metadata.json").read_text())["specs"][spec_name]
        self.assertEqual(metadata["file_sha256"], raw["pinned_hash"])

    def test_websocket_schema_lives_under_package_specs(self) -> None:
        package_specs_dir = ROOT / "packages" / "googleai_dart" / "specs"
        self.assertTrue((package_specs_dir / "live-api-schema.source.json").exists())
        self.assertTrue((package_specs_dir / "live-api-schema.json").exists())
        self.assertFalse(
            (ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "websocket-googleai" / "config" / "schema.json").exists()
        )

    def test_active_docs_and_skill_files_have_no_legacy_references(self) -> None:
        scan_roots = [
            ROOT / ".agents" / "shared" / "api-toolkit",
            ROOT / "docs" / "new_dart_api_client.md",
            *(ROOT / "packages").glob("*/.agents/skills"),
        ]
        offenders: list[str] = []
        for root in scan_roots:
            candidates = [root] if root.is_file() else [path for path in root.rglob("*") if path.is_file()]
            for path in candidates:
                if path.is_relative_to(TOOLKIT_ROOT / "tests"):
                    continue
                if path.suffix not in {".md", ".json", ".yaml", ".yml", ".py"}:
                    continue
                text = path.read_text()
                for banned in BANNED_REFERENCES:
                    if banned in text:
                        offenders.append(f"{path.relative_to(ROOT)} -> {banned}")
        self.assertEqual(offenders, [])

    def test_real_skill_labels_use_canonical_product_and_surface_names(self) -> None:
        for config_dir in CONFIG_DIRS:
            config = load_toolkit_config(config_dir)
            surface = "WebSocket" if config.manifest.surface == "websocket" else "OpenAPI"
            expected = (
                f'  display_name: "{config.package.display_name} {surface}"\n'
                f'  short_description: "Manage {config.package.display_name} {surface} workflow"\n'
            )
            skill_yaml = config_dir.parent / "agents" / "openai.yaml"
            self.assertIn(expected, skill_yaml.read_text(), msg=f"Unexpected skill label text in {skill_yaml}")

    def test_real_manifests_do_not_mark_skipped_entries_as_critical(self) -> None:
        offenders: list[str] = []
        for config_dir in CONFIG_DIRS:
            config = load_toolkit_config(config_dir)
            for entry in config.manifest.types.values():
                if entry.kind == "skip" and "critical" in entry.tags:
                    offenders.append(f"{config_dir}: {entry.key}")
        self.assertEqual(offenders, [])

    def test_client_skills_link_to_shared_alignment_and_review(self) -> None:
        references = ROOT / ".agents/shared/api-toolkit/references"
        skills = sorted((ROOT / "packages").glob("*/.agents/skills/*/config/specs.json"))
        self.assertTrue(skills)
        for specs in skills:
            skill = specs.parent.parent
            with self.subTest(skill=skill.name):
                entry = skill / "SKILL.md"
                checklist = skill / "references/REVIEW_CHECKLIST.md"
                self.assertIn(f"name: {skill.name}", entry.read_text().split("---")[1].splitlines())
                for page, target in (
                    (entry, references / "sdk-alignment.md"),
                    (entry, checklist),
                    (entry, skill / "references/package-guide.md"),
                    (entry, skill / "references/implementation-patterns.md"),
                    (checklist, references / "REVIEW_CHECKLIST-core.md"),
                ):
                    self.assertTrue(target.is_file(), target)
                    links = re.findall(r"\]\(([^)#]+)", page.read_text())
                    self.assertIn(target.resolve(), [(page.parent / link).resolve() for link in links])

    def test_yaml_preparation_uses_independent_parsers(self) -> None:
        recipe = TOOLKIT_ROOT / "references/yaml-candidate.md"
        text = recipe.read_text()
        self.assertRegex(text, r"yq\s+-o=json")
        self.assertIn("read_structured_file", text)
        for config in CONFIG_DIRS:
            spec = load_toolkit_config(config).get_spec(None)[1]
            if spec.url and spec.url.endswith((".yaml", ".yml")):
                with self.subTest(config=_config_label(config)):
                    entry = config.parent / "SKILL.md"
                    links = re.findall(r"\]\(([^)#]+)", entry.read_text())
                    self.assertIn(recipe.resolve(), [(entry.parent / link).resolve() for link in links])

    def test_ollama_server_and_client_evidence(self) -> None:
        skill = ROOT / "packages/ollama_dart/.agents/skills/openapi-ollama"
        entry = (skill / "SKILL.md").read_text()
        guide = (skill / "references/package-guide.md").read_text()
        for source in ("ollama/ollama/releases", "ollama/ollama-python", "ollama/ollama-js",
                       "api/client.go", "server/routes.go", "docs/openapi.yaml"):
            self.assertIn(source, entry + guide)
        self.assertIn("audit.reference_impl.ref", entry)
        self.assertRegex(entry, r"audit [^\n]*--include-excluded")
        self.assertRegex(guide, r"(?m)^\|[^\n]*embed[^\n]*\|[^\n]*embeddings\.create")

    def test_mistral_alignment_sources_and_transport_contracts(self) -> None:
        skill = ROOT / "packages/mistralai_dart/.agents/skills/openapi-mistral"
        config = load_toolkit_config(skill / "config").specs["main"]
        entry = (skill / "SKILL.md").read_text()
        for source in (config.url, config.audit.reference_impl.repo, "mistralai/client-ts",
                       "docs.mistral.ai/resources/release-notes"):
            self.assertIn(source, entry)
        self.assertIn("audit.reference_impl.ref", entry)
        self.assertRegex(entry, r"audit [^\n]*--include-excluded")
        patterns = (skill / "references/implementation-patterns.md").read_text()
        for contract in ("NDJSON", "x-api-key", "stream: false", "stream: true"):
            self.assertIn(contract, patterns)

    def test_alignment_requires_authorization_for_live_tests(self) -> None:
        references = TOOLKIT_ROOT / "references"
        workflow = references / "sdk-alignment.md"
        self.assertRegex(
            " ".join(workflow.read_text().lower().split()),
            r"(?:live|integration) tests?.{0,80}explicit (?:user )?(?:authorization|approval|permission)",
        )
        pages = [workflow, references / "REVIEW_CHECKLIST-core.md"]
        for specs in (ROOT / "packages").glob("*/.agents/skills/*/config/specs.json"):
            skill = specs.parent.parent
            pages.extend([skill / "SKILL.md", *(skill / "references").rglob("*.md")])
        unconditional = re.compile(
            r"(?i)(?:^|\b(?:always|must) |\*\*: )(?:run|execute) (?:an? |the )?(?:live|integration) tests?\b"
        )
        for page in pages:
            with self.subTest(page=page.relative_to(ROOT)):
                for sentence in re.split(r"(?<=[.!?])\s+|\n\s*\n|\n- (?:\[ \] )?", page.read_text()):
                    sentence = " ".join(sentence.split())
                    if unconditional.search(sentence):
                        self.assertRegex(sentence, r"(?i)\b(?:authori[sz]\w*|approval|permission)\b")

    def test_real_skill_workflows_describe_candidate_spec_promotion(self) -> None:
        for config_dir in CONFIG_DIRS:
            text = (config_dir.parent / "SKILL.md").read_text()
            self.assertIn("latest-<spec>.json", text, msg=f"Missing candidate spec guidance in {config_dir}")
            self.assertIn("/specs/", text, msg=f"Missing canonical spec guidance in {config_dir}")

    def test_real_skill_docs_describe_repo_root_command_usage(self) -> None:
        expected = "run the repo-relative examples from the repository root"
        for config_dir in CONFIG_DIRS:
            text = (config_dir.parent / "SKILL.md").read_text()
            self.assertIn(expected, text, msg=f"Missing repo-root guidance in {config_dir}")
            self.assertNotIn("Commands work from any directory", text, msg=f"Stale command guidance in {config_dir}")

    def test_real_local_file_specs_omit_remote_fetch_fields(self) -> None:
        offenders: list[str] = []
        for config_dir in CONFIG_DIRS:
            raw = json.loads((config_dir / "specs.json").read_text())
            for spec_name, spec in raw["specs"].items():
                if spec.get("fetch_mode") != "local_file":
                    continue
                remote_only = sorted(key for key in ("url", "requires_auth", "auth_env_vars") if key in spec)
                if remote_only:
                    offenders.append(f"{config_dir}:{spec_name} -> {', '.join(remote_only)}")
        self.assertEqual(offenders, [])

    def test_requires_auth_false_specs_do_not_declare_auth_env_vars(self) -> None:
        offenders: list[str] = []
        for config_dir in CONFIG_DIRS:
            raw = json.loads((config_dir / "specs.json").read_text())
            for spec_name, spec in raw["specs"].items():
                if spec.get("requires_auth") is False and spec.get("auth_env_vars"):
                    offenders.append(f"{config_dir}:{spec_name}")
        self.assertEqual(offenders, [])

    def test_public_remote_skill_docs_do_not_claim_auth_when_fetch_is_public(self) -> None:
        expected = {
            ROOT / "packages" / "anthropic_sdk_dart" / ".agents" / "skills" / "openapi-anthropic" / "SKILL.md",
            ROOT / "packages" / "mistralai_dart" / ".agents" / "skills" / "openapi-mistral" / "SKILL.md",
            ROOT / "packages" / "openai_dart" / ".agents" / "skills" / "openapi-openai" / "SKILL.md",
        }
        for path in expected:
            self.assertIn("- Auth: No auth env vars required.", path.read_text(), msg=f"Unexpected auth guidance in {path}")

    def test_googleai_alignment_surfaces_and_provenance(self) -> None:
        package = ROOT / "packages/googleai_dart"
        guide = package / ".agents/google-alignment.md"
        skills = package / ".agents/skills"
        specs = package / "specs"
        metadata = json.loads((specs / "spec_metadata.json").read_text())
        pins = {repo: info["commit"] for repo, info in metadata["alignment"]["sdk_revisions"].items()}
        rows = set()
        for path in skills.glob("*/config/specs.json"):
            skill = path.parent.parent
            config = json.loads(path.read_text())
            links = re.findall(r"\]\(([^)#]+)", (skill / "SKILL.md").read_text())
            targets = {(skill / link).resolve() for link in links}
            self.assertIn(guide.resolve(), targets)
            for sibling in ("openapi-googleai", "websocket-googleai"):
                if skill.name != sibling:
                    self.assertIn((skills / sibling / "SKILL.md").resolve(), targets)
            for name, spec in config["specs"].items():
                row = (skill.name, name, spec["local_file"])
                rows.add(row)
                self.assertIn(" | ".join(row), guide.read_text())
                canonical = (specs / spec["local_file"]).read_bytes()
                evidence = metadata["specs"][name]
                self.assertEqual(sha256(canonical).hexdigest(), evidence["sha256"], name)
                if name == "live":
                    source = (package / spec["source_file"]).read_bytes()
                    self.assertEqual(sha256(source).hexdigest(), evidence["source_sha256"])
                    self.assertEqual(json.loads(source), json.loads(canonical))
                    self.assertEqual(json.loads(source)["info"]["reference_commits"], pins)
                else:
                    ref = spec["audit"]["reference_impl"]
                    self.assertEqual(ref["ref"], pins[ref["repo"]])
        self.assertEqual(rows, {
            ("openapi-googleai", "main", "openapi.json"),
            ("openapi-googleai", "interactions", "openapi-interactions.json"),
            ("websocket-googleai", "live", "live-api-schema.json"),
        })

    def test_googleai_main_spec_uses_header_auth_transport(self) -> None:
        specs_path = ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "openapi-googleai" / "config" / "specs.json"
        raw = json.loads(specs_path.read_text())
        self.assertEqual(
            raw["specs"]["main"].get("auth"),
            {
                "location": "header",
                "name": "x-goog-api-key",
                "prefix": "",
            },
        )

    def test_real_package_guides_use_package_and_surface_titles(self) -> None:
        for config_dir in CONFIG_DIRS:
            config = load_toolkit_config(config_dir)
            surface = "WebSocket" if config.manifest.surface == "websocket" else "OpenAPI"
            guide_path = config_dir.parent / "references" / "package-guide.md"
            self.assertTrue(guide_path.exists(), msg=f"Missing package guide for {config_dir}")
            title = guide_path.read_text().splitlines()[0]
            self.assertEqual(title, f"# {config.package.name} {surface} Package Guide", msg=f"Unexpected title in {guide_path}")

    def test_real_implementation_patterns_link_to_shared_core_from_skill_directory(self) -> None:
        expected_link = "[implementation-patterns-core.md](../../../../../../.agents/shared/api-toolkit/references/implementation-patterns-core.md)"
        for config_dir in CONFIG_DIRS:
            patterns_path = config_dir.parent / "references" / "implementation-patterns.md"
            self.assertTrue(patterns_path.exists(), msg=f"Missing implementation patterns for {config_dir}")
            text = patterns_path.read_text()
            self.assertIn(expected_link, text, msg=f"Unexpected shared core link in {patterns_path}")

    def test_shared_generic_assets_do_not_hardcode_googleai_package(self) -> None:
        for path in (
            TOOLKIT_ROOT / "assets" / "example_template.dart",
            TOOLKIT_ROOT / "assets" / "test_template.dart",
        ):
            text = path.read_text()
            self.assertNotIn("package:googleai_dart", text, msg=f"Found hardcoded googleai import in {path}")

    def test_real_manifest_coverage_aliases_match_audited_grouped_resources(self) -> None:
        expected = {
            ROOT / "packages" / "anthropic_sdk_dart" / ".agents" / "skills" / "openapi-anthropic" / "config": {
                "resource_aliases": {"organizations": "organization"},
                "excluded_resources": [],
            },
            ROOT / "packages" / "chromadb" / ".agents" / "skills" / "openapi-chromadb" / "config": {
                "resource_aliases": {
                    "healthcheck": "health",
                    "heartbeat": "health",
                    "pre_flight_checks": "health",
                    "reset": "health",
                    "version": "health",
                },
                "excluded_resources": [],
            },
            ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "openapi-googleai" / "config": {
                "resource_aliases": {
                    "dynamic": "models",
                    "environments:create": "environments",
                    "environments:list": "environments",
                    "files:register": "files",
                    "upload": "environments",
                },
                "excluded_resources": [],
            },
            ROOT / "packages" / "mistralai_dart" / ".agents" / "skills" / "openapi-mistral" / "config": {
                "resource_aliases": {
                    "client": "realtime",
                    "context": "managed_search_indexes",
                    "whoami": "users",
                },
                "excluded_resources": [],
            },
            ROOT / "packages" / "ollama_dart" / ".agents" / "skills" / "openapi-ollama" / "config": {
                "resource_aliases": {
                    "copy": "models",
                    "create": "models",
                    "delete": "models",
                    "ps": "models",
                    "pull": "models",
                    "push": "models",
                    "show": "models",
                    "tags": "models",
                    "generate": "completions",
                    "embed": "embeddings",
                    "systemone": "system_one",
                    "web_fetch": "web",
                    "web_search": "web",
                },
                "excluded_resources": [],
            },
        }
        for config_dir, coverage_expectation in expected.items():
            with self.subTest(config=_config_label(config_dir)):
                raw = json.loads((config_dir / "manifest.json").read_text())
                coverage = raw["coverage"]
                self.assertEqual(coverage.get("resource_aliases", {}), coverage_expectation["resource_aliases"], msg=f"Unexpected resource_aliases in {config_dir}")
                self.assertEqual(coverage.get("excluded_resources", []), coverage_expectation["excluded_resources"], msg=f"Unexpected excluded_resources in {config_dir}")

    def test_real_manifest_skips_are_acknowledged_and_explained(self) -> None:
        for config_dir in CONFIG_DIRS:
            config = load_toolkit_config(config_dir)
            for entry in config.manifest.types.values():
                if entry.kind == "skip":
                    with self.subTest(config=_config_label(config_dir), spec=entry.spec, key=entry.key):
                        self.assertIn("acknowledged", entry.tags)
                        self.assertTrue((entry.note or "").strip(), "Missing skip rationale")

    def test_real_manifest_skip_keys_match_audited_snapshot(self) -> None:
        actual = {}
        for config_dir in CONFIG_DIRS:
            label = _config_label(config_dir)
            if label == "anthropic_sdk_dart/openapi-anthropic":
                continue
            config = load_toolkit_config(config_dir)
            groups = {}
            for entry in config.manifest.types.values():
                if entry.kind == "skip":
                    groups.setdefault(entry.spec, []).append(entry.key)
            actual[label] = {spec: sorted(keys) for spec, keys in groups.items()}
        for label in sorted(actual.keys() | EXPECTED_SKIPS.keys()):
            with self.subTest(config=label):
                self.assertEqual(actual.get(label), EXPECTED_SKIPS.get(label))

    def test_anthropic_manifest_skip_keys_match_promoted_snapshot(self) -> None:
        config_dir = ROOT / "packages" / "anthropic_sdk_dart" / ".agents" / "skills" / "openapi-anthropic" / "config"
        config = load_toolkit_config(config_dir)
        skipped = sorted(entry.key for entry in config.manifest.types.values() if entry.kind == "skip")
        self._assert_anthropic_skips(skipped)

    def _assert_anthropic_skips(self, skipped: list[str]) -> None:
        self.assertEqual(len(skipped), 957)
        self.assertEqual(
            sha256("\n".join(skipped).encode()).hexdigest(),
            "38c70bf01f11f47363b293729758cc7cbd607062878fdb626ae87509e7d1e9d2",
        )

    def test_real_documentation_exclusions_match_audited_snapshot(self) -> None:
        actual = {}
        for config_dir in CONFIG_DIRS:
            raw = json.loads((config_dir / "documentation.json").read_text())
            excluded_resources = sorted(raw.get("excluded_resources", []))
            excluded_from_examples = sorted(raw.get("excluded_from_examples", []))
            if excluded_resources or excluded_from_examples:
                actual[_config_label(config_dir)] = {
                    "excluded_resources": excluded_resources,
                    "excluded_from_examples": excluded_from_examples,
                }
        for label in sorted(actual.keys() | EXPECTED_DOC_EXCLUSIONS.keys()):
            with self.subTest(config=label):
                self.assertEqual(actual.get(label), EXPECTED_DOC_EXCLUSIONS.get(label))

    def _assert_verification(self, label: str, exit_code: int, payload: dict, *, full: bool) -> None:
        results = payload["results"]
        checks = ["implementation", "exports", "docs", "readme", "consistency"] if full else ["implementation"]
        self.assertCountEqual(results, checks)
        expected_internal = OPENAI_INTERNAL_MODELS if full and label == "openai_dart/openapi-openai" else []
        self.assertEqual(exit_code, 0)
        self.assertEqual(payload["summary"]["failing_checks"], [])
        for check in checks:
            errors = [issue for issue in results[check].get("issues", []) if issue["level"] == "error"]
            self.assertEqual(errors, [], msg=check)
            rows = sorted(
                [r["name"], _diagnostic_path(r.get("file")), r["level"], r["message"], r["basis"]]
                for r in results[check].get("reviewed_advisories", [])
            )
            if (label, check) in ADVISORIES:
                self.assertEqual((len(rows), sha256(json.dumps(rows).encode()).hexdigest()), ADVISORIES[label, check])
                self.assertFalse(results[check]["issues"])
            else:
                self.assertFalse(rows)
        reviewed = sorted(
            [row["name"], _diagnostic_path(row["file"]), row["message"], row["basis"]]
            for row in results["implementation"].get("reviewed_diagnostics", [])
        )
        if label in REVIEWED:
            self.assertEqual([len(reviewed), sha256(json.dumps(reviewed).encode()).hexdigest()], REVIEWED[label])
        else:
            self.assertFalse(reviewed)
        if full:
            exports = [_diagnostic_path(path) for path in results["exports"]["missing_exports"]]
            self.assertEqual(exports, [])
            self.assertCountEqual(results["exports"]["internal_models"], expected_internal)

    def test_diagnostic_paths_preserve_identity_across_platforms(self) -> None:
        self.assertIsNone(_diagnostic_path(None))
        self.assertEqual(_diagnostic_path(r"lib\src\example.dart"), "lib/src/example.dart")
        for path in (r"lib\other\example.dart", r"lib\src\Example.dart", r"lib\src\..\example.dart"):
            with self.subTest(path=path):
                self.assertNotEqual(_diagnostic_path(path), "lib/src/example.dart")

    def test_real_implementation_verify_reports_skip_summary(self) -> None:
        for config_dir in CONFIG_DIRS:
            label = _config_label(config_dir)
            with self.subTest(config=label):
                exit_code, payload = command_verify(
                    type(
                        "Args",
                        (),
                        {
                            "config_dir": config_dir,
                            "spec_name": None,
                            "checks": "implementation",
                            "scope": "all",
                            "type_name": None,
                            "baseline": None,
                            "git_ref": None,
                        },
                    )()
                )
                self._assert_verification(label, exit_code, payload, full=False)
                spec_name = load_toolkit_config(config_dir).get_spec(None)[0]
                self._assert_skip_summary(label, spec_name, payload)

    def _assert_skip_summary(self, label: str, spec_name: str, payload: dict) -> None:
        summary = payload["results"]["implementation"]["coverage_summary"]
        implementation = payload["results"]["implementation"]
        if label == "openai_dart/openapi-openai":
            self.assertEqual(len(implementation["value_codecs"]), 161)
            self.assertEqual(summary["alternative_count"], 6)
            self.assertEqual(len(implementation["enum_discovery"]["checked_untracked_enums"]), 44)
            self.assertEqual(len(implementation["enum_discovery"]["fixture_enum_carriers"]), 50)
            self.assertFalse(implementation["enum_discovery"]["unmatched_enum_schemas"])
            self.assertEqual(len(summary["fixture_skips"]), 26)
            self.assertEqual(len(summary["historical_skips"]), 7)
            self.assertFalse(summary["unverified_skips"])
        if label == "open_responses/openapi-open-responses":
            self.assertEqual(summary["alternative_count"], 13)
            self.assertEqual(len(summary["fixture_skips"]), 2)
            self.assertFalse(summary["unverified_skips"])
            self.assertFalse(implementation["enum_discovery"]["unmatched_enum_schemas"])
            self.assertEqual(len(implementation["enum_discovery"]["checked_untracked_enums"]), 14)
        keys = summary["skipped_keys"]
        if label == "anthropic_sdk_dart/openapi-anthropic":
            self._assert_anthropic_skips(keys)
        else:
            self.assertEqual(keys, EXPECTED_SKIPS[label][spec_name])
        self.assertIs(summary["partial_coverage"], bool(keys))
        self.assertEqual(summary["direct_count"], summary["selected_entry_count"])
        self.assertCountEqual([
            *summary["alternatives"], *summary.get("fixture_skips", {}),
            *summary.get("historical_skips", {}), *summary["unverified_skips"],
        ], keys)
        self.assertEqual(summary["skipped_entry_count"], len(keys))
        self.assertEqual(summary["acknowledged_skip_count"], len(keys))
        self.assertEqual(summary["unacknowledged_skip_count"], 0)
        self.assertEqual(summary["unacknowledged_keys"], [])
        self.assertEqual(summary["selected_entry_count"], summary["manifest_entry_count"] - len(keys))

    def test_real_docs_verify_reports_exclusion_summary(self) -> None:
        for config_dir in CONFIG_DIRS:
            label = _config_label(config_dir)
            with self.subTest(config=label):
                exit_code, payload = command_verify(
                    type(
                        "Args",
                        (),
                        {
                            "config_dir": config_dir,
                            "spec_name": None,
                            "checks": "docs",
                            "scope": "all",
                            "type_name": None,
                            "baseline": None,
                            "git_ref": None,
                        },
                    )()
                )
                self.assertEqual(exit_code, 0, msg=f"{config_dir}: {payload['summary']}")
                result = payload["results"]["docs"]
                expected_exclusions = EXPECTED_DOC_EXCLUSIONS[label]
                self.assertEqual(result["coverage_summary"]["excluded_resources"], expected_exclusions["excluded_resources"])
                self.assertEqual(result["coverage_summary"]["excluded_from_examples"], expected_exclusions["excluded_from_examples"])
                if result["coverage_summary"]["partial_coverage"]:
                    self.assertIn("docs", payload["summary"]["warning_checks"], msg=f"{config_dir}: missing docs warning summary")

    def test_full_verify_matches_reviewed_diagnostics_for_all_real_skills(self) -> None:
        for config_dir in CONFIG_DIRS:
            label = _config_label(config_dir)
            with self.subTest(config=label):
                exit_code, payload = command_verify(
                    type(
                        "Args",
                        (),
                        {
                            "config_dir": config_dir,
                            "spec_name": None,
                            "checks": "all",
                            "scope": "all",
                            "type_name": None,
                            "baseline": None,
                            "git_ref": None,
                        },
                    )()
                )
                self._assert_verification(label, exit_code, payload, full=True)

    def test_openapi_googleai_full_verify_passes_for_each_spec(self) -> None:
        config_dir = ROOT / "packages" / "googleai_dart" / ".agents" / "skills" / "openapi-googleai" / "config"
        for spec_name in ("main", "interactions"):
            exit_code, payload = command_verify(
                type(
                    "Args",
                    (),
                    {
                        "config_dir": config_dir,
                        "spec_name": spec_name,
                        "checks": "all",
                        "scope": "all",
                        "type_name": None,
                        "baseline": None,
                        "git_ref": None,
                    },
                )()
            )
            with self.subTest(spec=spec_name):
                self._assert_verification(_config_label(config_dir), exit_code, payload, full=True)
                self._assert_skip_summary(_config_label(config_dir), spec_name, payload)


if __name__ == "__main__":
    unittest.main()
