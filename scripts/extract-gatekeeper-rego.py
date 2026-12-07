#!/usr/bin/env python3
"""Extract the Rego blocks from the Gatekeeper ConstraintTemplates so
`opa fmt --check` and `opa check` can validate them like any other
Rego source. Usage: extract_gatekeeper_rego.py <output-dir>"""

import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    out_dir = Path(sys.argv[1])
    out_dir.mkdir(parents=True, exist_ok=True)
    for path in sorted((ROOT / "gatekeeper" / "templates").glob("*.yaml")):
        doc = yaml.safe_load(path.read_text())
        rego = doc["spec"]["targets"][0]["rego"]
        name = doc["metadata"]["name"]
        (out_dir / f"{name}.rego").write_text(rego)
        print(f"extracted {path.name} -> {name}.rego")
    return 0


if __name__ == "__main__":
    sys.exit(main())
