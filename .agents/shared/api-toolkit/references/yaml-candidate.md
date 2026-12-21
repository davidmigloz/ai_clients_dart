# Prepare a YAML candidate

Use an isolated preparation worktree and a shell with Mike Farah yq v4,
Python and PyYAML installed in the toolkit environment
(`python3 -m pip install PyYAML`). Record Python, PyYAML and yq versions.
Resolve immutable sources before downloading. For mutable-only providers
archive the exact bytes with URL and UTC acquisition time. Set `source_url`
as directed by the package skill. Run from repo root in one shell.

Download once and compare an independent YAML 1.2 conversion with the
toolkit loader on those same bytes. Avoid remote toolkit fetch, which can
overwrite provider metadata. Retain the archive outside shared scratch.

```bash
archive=$(mktemp -d)
(
  set -eu
  cd "${archive:?}"
  curl -fsSL --retry 2 -o openapi.yaml "${source_url:?}"
  shasum -a 256 openapi.yaml
  yq -o=json '.' openapi.yaml > parsed.json
  python3 -c 'import json, sys; print(json.dumps(json.load(sys.stdin), sort_keys=True, indent=2, allow_nan=False))' < parsed.json > openapi.json
  shasum -a 256 openapi.json
)
```

```bash
PYTHONPATH=.agents/shared/api-toolkit python3 - "${archive:?}" <<'PYTHON'
import sys
from pathlib import Path
from api_toolkit.config import read_structured_file, write_json
folder = Path(sys.argv[1])
write_json(folder / "toolkit.json", read_structured_file(folder / "openapi.yaml"))
PYTHON
diff -u "$archive/toolkit.json" "$archive/openapi.json"
```

Stop on preparation errors. Investigate every difference including numeric
bounds, booleans, nulls and quoted strings.
For each difference cite the upstream declaration and justify the selected
representation. Stop on unexplained differences. Record both SHA-256 values
and the normalization recipe. Stage only the reviewed normalized file.
Compare the staged candidate byte for byte with the archive before review,
audit and promotion. See [#721](https://github.com/davidmigloz/ai_clients_dart/issues/721).
