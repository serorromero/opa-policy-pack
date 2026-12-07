#!/usr/bin/env bash
# Check the example manifests against the policies with conftest:
# the good example must pass, and every bad example must be rejected.
set -euo pipefail

CONFTEST="${CONFTEST:-conftest}"

cd "$(dirname "$0")/.."

echo "== good example must pass =="
"$CONFTEST" test --all-namespaces --policy policies examples/good

echo "== bad examples must fail =="
for f in examples/bad/*.yaml; do
  if "$CONFTEST" test --all-namespaces --policy policies "$f" >/dev/null 2>&1; then
    echo "FAIL: $f unexpectedly passed conftest"
    exit 1
  fi
  echo "OK: $f correctly rejected"
done

echo "check-examples.sh OK"
