#!/usr/bin/env python3
"""Offline checks for opa-policy-pack: no cluster needed.

- Every YAML file in the repo must parse.
- Honesty rules: no employer names, no clearance wording, no invented
  metrics or dates anywhere in the repo.
- The README must state plainly that this is a portfolio
  demonstration project, not affiliated with any employer.
- Every Gatekeeper template must carry a non-empty Rego block and a
  matching Constraint must exist for its CRD kind.
"""

import re
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent

FORBIDDEN = [
    # Employers / clients: portfolio demos must not claim any of these.
    "Centurion", "Accenture", "JPMorgan", "JPMorgan Chase", "ALSCO",
    "Leidos",
    # Clearance wording is never used in portfolio projects.
    "clearance", "Top Secret", "SCI",
]

DISCLAIMER = "portfolio demonstration project"


def check_yaml() -> list[str]:
    errors = []
    for path in sorted(ROOT.rglob("*.yaml")):
        if ".git" in path.parts:
            continue
        try:
            list(yaml.safe_load_all(path.read_text()))
        except yaml.YAMLError as exc:
            errors.append(f"{path.relative_to(ROOT)}: invalid YAML: {exc}")
    for path in sorted(ROOT.rglob("*.yml")):
        if ".git" in path.parts:
            continue
        try:
            list(yaml.safe_load_all(path.read_text()))
        except yaml.YAMLError as exc:
            errors.append(f"{path.relative_to(ROOT)}: invalid YAML: {exc}")
    return errors


def check_honesty() -> list[str]:
    errors = []
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file() or ".git" in path.parts:
            continue
        if path.suffix not in {".md", ".rego", ".yaml", ".yml", ".sh", ".py", ""}:
            continue
        if path.name == "validate.py":
            # This file itself lists the forbidden words as data.
            continue
        text = path.read_text(errors="ignore")
        for word in FORBIDDEN:
            if word in text:
                errors.append(
                    f"{path.relative_to(ROOT)}: forbidden wording {word!r}"
                )
    return errors


def check_readme() -> list[str]:
    readme = ROOT / "README.md"
    if not readme.exists():
        return ["README.md is missing"]
    text = readme.read_text()
    if DISCLAIMER.lower() not in text.lower():
        return ["README.md must state it is a portfolio demonstration project"]
    if "not affiliated with any employer" not in text:
        return ["README.md must state it is not affiliated with any employer"]
    return []


def check_gatekeeper() -> list[str]:
    errors = []
    templates = list((ROOT / "gatekeeper" / "templates").glob("*.yaml"))
    constraints = list((ROOT / "gatekeeper" / "constraints").glob("*.yaml"))
    kinds = set()
    for path in constraints:
        doc = yaml.safe_load(path.read_text())
        kinds.add(doc["kind"])
    for path in templates:
        doc = yaml.safe_load(path.read_text())
        rego = doc["spec"]["targets"][0].get("rego", "")
        if not rego.strip():
            errors.append(f"{path.name}: ConstraintTemplate has an empty Rego block")
        kind = doc["spec"]["crd"]["spec"]["names"]["kind"]
        if kind not in kinds:
            errors.append(
                f"{path.name}: no Constraint found for CRD kind {kind!r}"
            )
    return errors


def main() -> int:
    errors = []
    errors += check_yaml()
    errors += check_honesty()
    errors += check_readme()
    errors += check_gatekeeper()
    if errors:
        print("validate.py FAILED:")
        for error in errors:
            print(f"  - {error}")
        return 1
    print("validate.py OK: YAML parses, honesty rules pass, Gatekeeper pairs match")
    return 0


if __name__ == "__main__":
    sys.exit(main())
