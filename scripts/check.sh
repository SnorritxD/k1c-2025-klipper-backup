#!/bin/sh

set -u

PASSED=0
FAILED=0

pass() {
    echo "[PASS] $1"
    PASSED=$((PASSED + 1))
}

fail() {
    echo "[FAIL] $1"
    FAILED=$((FAILED + 1))
}

echo "======================================"
echo " K1C-2025 Klipper Backup Checks"
echo "======================================"
echo

echo "[1/4] Shell syntax"

if sh -n install.sh; then
    pass "POSIX shell syntax"
else
    fail "POSIX shell syntax"
fi

echo
echo "[2/4] ShellCheck"

if shellcheck install.sh; then
    pass "ShellCheck"
else
    fail "ShellCheck"
fi

echo
echo "[3/4] YAML lint"

if yamllint .github/dependabot.yml .github/workflows/shellcheck.yml; then
    pass "YAML lint"
else
    fail "YAML lint"
fi

echo
echo "[4/4] Dependabot schema"

if check-jsonschema \
    --schemafile https://json.schemastore.org/dependabot-2.0.json \
    .github/dependabot.yml
then
    pass "Dependabot schema"
else
    fail "Dependabot schema"
fi

echo
echo "======================================"
echo " Resultaat: $PASSED passed, $FAILED failed"
echo "======================================"

if [ "$FAILED" -gt 0 ]; then
    exit 1
fi

echo "All local checks passed."
exit 0
