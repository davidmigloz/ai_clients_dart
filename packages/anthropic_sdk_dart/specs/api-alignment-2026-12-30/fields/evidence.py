"""Check the observed projection and label each declared field."""

import json

import index


def check(value, actual, path, omitted):
    if isinstance(value, dict) and isinstance(actual, dict):
        for k, v in value.items():
            if k not in actual:
                if v is not None:
                    raise ValueError(f"{path}.{k} lost")
                omitted.append(f"{path}.{k}")
            else:
                check(v, actual[k], f"{path}.{k}", omitted)
    elif isinstance(value, list) and isinstance(actual, list):
        for i, (x, y) in enumerate(zip(value, actual, strict=True)):
            check(x, y, f"{path}[{i}]", omitted)
    elif value != actual or isinstance(value, bool) != isinstance(actual, bool):
        raise ValueError(f"{path} changed from {value!r} to {actual!r}")


def verify(out):
    cases = json.loads((out / "cases.json").read_bytes())
    results = map(json.loads, (out / "results").read_text().splitlines())
    omitted, coverage, copies = [], {}, 0
    for (name, codec, mode, wire, original), result in zip(cases, results, strict=True):
        label = f"{name}/{mode}"
        if "error" in result or (
            codec != "ApiException" and result.get("equal") is not True
        ):
            raise ValueError(
                f"Decode or equality failure on {label}: {result.get('error')}"
            )
        if "copy" in result:
            if result["copy"] is not True:
                raise ValueError(f"Copy failure on {label}")
            copies += 1
        # The deprecated output_format input migrates to output_config.format.
        if mode == "alternative" and name in {
            "BetaCountMessageTokensParams",
            "BetaCreateMessageParams",
        }:
            wire["output_config"] = {"format": wire.pop("output_format")}
            if "output_format" in result["wire"]:
                raise ValueError(f"{label} still emits a retired alias")
        # On fallback overrides and first-turn diagnostics, losing a null
        # can silently restore inheritance. Compare the exact override object.
        if name in {"BetaFallbackConfigV2", "DiagnosticsParam", "BetaDiagnosticsParam"}:
            actual = result["wire"]
            if name == "BetaFallbackConfigV2" and wire.get("max_tokens") is None:
                wire.pop("max_tokens", None)
            if actual != wire:
                raise ValueError(f"Presence changed on {label}")
        check(wire, result["wire"], label, omitted)
        row = coverage.setdefault(
            name, {"codec": codec, "values": set(), "nulls": set()}
        )
        for key, v in original.items():
            row["nulls" if v is None else "values"].add(key)
    (out / "omissions.txt").write_text("".join(f"{line}\n" for line in omitted))
    summary = {
        "cases": len(cases),
        "copies": copies,
        "schemas": len(coverage),
        "errors": sum(v["codec"] == "ApiException" for v in coverage.values()),
        "omitted_nulls": len(omitted),
        "omissions_hash": index.digest(omitted),
    }
    return coverage, summary


def controls():
    for value, actual in [
        ({"a": {"b": 1}}, {"a": {}}),
        ([True], [1]),
        ([1], []),
        ([1, 2], [2, 1]),
        ({"a": False}, {"a": True}),
    ]:
        try:
            check(value, actual, "negative", [])
        except ValueError:
            continue
        raise ValueError("Field-loss control did not fail")
