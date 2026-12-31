"""Reconcile each current occurrence against the immutable #820 explanations."""
import csv
import json
import sys
from collections import Counter
from pathlib import Path


def main(report):
    results = json.loads(Path(report).read_text())["results"]
    implementation = results["implementation"]
    if implementation["scope"] != "all" or len(implementation["value_codecs"]) != 161:
        raise SystemExit("Expected full verification with 161 value codecs")
    # #916 corrects the flat Responses schema association. Keep both dated
    # snapshots reproducible without accepting any other diagnostic changes.
    contracts = "fixture_skips" in implementation["coverage_summary"]
    actual = Counter(
        (check, issue["level"], issue["name"], issue.get("file", ""), issue["message"])
        for check in ("implementation", "consistency", "docs", "readme", "exports")
        for issue in results[check]["issues"]
    )
    expected, bases = Counter(), Counter()
    ledger = Path(__file__).resolve().parents[1] / "820/diagnostics.tsv"
    with ledger.open() as stream:
        for row in csv.DictReader(stream, delimiter="\t"):
            if not row["stages"].endswith("1"):
                continue
            check, level, name, file, message, basis = (
                row[k] for k in ("check", "level", "name", "file", "message", "basis")
            )
            if basis in {"split", "internal", "agent-dispatch"}:
                continue
            if check == "consistency" and name == "AgentToolResource" and "'transport'" in message:
                continue
            if check == "implementation":
                if name == "BetaWebSearchPreviewTool" and "List<BetaSearchContentType>" in message:
                    continue
                if name in implementation["value_codecs"]:
                    continue
                if name == "LiveInputToolBranch9":
                    message = message.replace("'Tool'", "'ReplayTool'")
                if "List<ReplayTool>" in message:
                    if name == "LiveInputAdditionalToolsItemParam":
                        continue
                    message = message.replace("List<ReplayTool>", "List<LiveInputTool>")
            if contracts and name == "TextResponseFormatJsonSchema" and check == "implementation":
                file = "lib/src/models/responses/config/text_config.dart"
            expected[check, level, name, file, message] += 1
            bases[basis] += 1
    if contracts:
        expected["implementation", "info", "Reasoning",
                 "lib/src/models/responses/config/reasoning_config.dart",
                 "Property 'generate_summary' is typed as 'ReasoningSummary' but spec suggests 'String'"] += 1
        expected["implementation", "warning", "ResponseFormat",
                 "lib/src/models/common/response_format.dart",
                 "Spec union 'TextResponseFormatConfiguration' has member 'TextResponseFormatJsonSchema' "
                 "not in 'ResponseFormat' discriminator mapping"] += 1
        for key in ("embedding_weight", "text_weight"):
            expected["implementation", "info", "BetaHybridSearchOptions",
                     "lib/src/models/responses/tools/response_tool.dart",
                     f"Property '{key}' is typed as 'num' but spec suggests 'double'"] += 1
        bases["representation"] += 3
        bases["contextual-union"] += 1
    if actual != expected or actual.total() != (2749 if contracts else 2745):
        raise SystemExit(f"New {actual - expected}\nRemoved {expected - actual}")
    if results["exports"]["missing_exports"] or len(results["exports"]["internal_models"]) != 12:
        raise SystemExit("Internal model boundary changed")
    print(actual.total(), bases.most_common())


if __name__ == "__main__":
    main(sys.argv[1])
