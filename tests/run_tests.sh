#!/bin/bash
# amalgame-mail-dkim — Test Runner. Round-trips DKIM sign/verify.
# Dependency closure: amalgame-crypto (pure-AM facade, via --external).
set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PKG_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

if [ $# -ge 1 ]; then AMC="$1"; elif [ -n "${AMC:-}" ]; then :
elif command -v amc >/dev/null 2>&1; then AMC="$(command -v amc)"
else echo "ERROR: amc not found." >&2; exit 2; fi
AMC_DIR="$(cd "$(dirname "$AMC")" && pwd)"
[ -n "${AMC_RUNTIME:-}" ] && [ -d "$AMC_RUNTIME" ] || AMC_RUNTIME="$AMC_DIR/runtime"

sib() { local v="${!1:-}"; if [ -n "$v" ] && [ -d "$v" ]; then echo "$v"; return; fi
        if [ -d "$PKG_DIR/../$2" ]; then (cd "$PKG_DIR/../$2" && pwd); return; fi; echo ""; }
CRYPTO_DIR="$(sib AMALGAME_CRYPTO amalgame-crypto)"
[ -n "$CRYPTO_DIR" ] || { echo "ERROR: amalgame-crypto not found (sibling)"; exit 2; }

GREEN='\033[0;32m'; RED='\033[0;31m'; NC='\033[0m'
echo "  amc:    $AMC ($("$AMC" --version 2>&1 | head -1))"
echo "  crypto: $CRYPTO_DIR"
BUILD_DIR="$(mktemp -d -t amd-tests-XXXXXX)"
INC="-I$AMC_RUNTIME"
EXT="--external $CRYPTO_DIR/facade.am"
trap 'rm -f "$PKG_DIR/_test.am"; rm -rf "$BUILD_DIR"' EXIT

echo "── build crypto.o ──"
"$AMC" --lib -o "$BUILD_DIR/crypto" "$CRYPTO_DIR/facade.am" >/dev/null 2>&1
gcc -O2 $INC -Wno-incompatible-pointer-types -c "$BUILD_DIR/crypto.c" -o "$BUILD_DIR/crypto.o" 2>"$BUILD_DIR/g.log" \
    || { echo -e "${RED}crypto build failed${NC}"; cat "$BUILD_DIR/g.log"; exit 1; }

echo "── build dkim facade.o ──"
( cd "$PKG_DIR" && "$AMC" --lib -o "$BUILD_DIR/facade" facade.am $EXT ) 2>&1 | tail -12
gcc -O2 $INC -Wno-incompatible-pointer-types -c "$BUILD_DIR/facade.c" -o "$BUILD_DIR/facade.o" 2>"$BUILD_DIR/g.log" \
    || { echo -e "${RED}facade build failed${NC}"; cat "$BUILD_DIR/g.log"; exit 1; }

echo "── build + run test ──"
cp "$SCRIPT_DIR/dkim_test.am" "$PKG_DIR/_test.am"
( cd "$PKG_DIR" && "$AMC" -o "$BUILD_DIR/test" _test.am $EXT --external facade.am ) 2>&1 | tail -12
gcc -O2 $INC -Wno-incompatible-pointer-types "$BUILD_DIR/test.c" \
    "$BUILD_DIR/facade.o" "$BUILD_DIR/crypto.o" \
    -lgc -lm -lssl -lcrypto -lpthread -o "$BUILD_DIR/test" 2>"$BUILD_DIR/g.log" \
    || { echo -e "${RED}test link failed${NC}"; cat "$BUILD_DIR/g.log"; exit 1; }

OUT="$("$BUILD_DIR/test" 2>&1)"; echo "$OUT"
PASS=0; FAIL=0
check() { if echo "$OUT" | grep -qF "$1"; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); echo -e "  ${RED}MISSING${NC}: $1"; fi; }
check "[PASS] sign produces header"
check "[PASS] verify round-trip"
check "[PASS] body tamper rejected"
check "[PASS] header tamper rejected"
check "[PASS] wrong key rejected"
check "[PASS] verify second message"
echo "$OUT" | grep -q "\[FAIL\]" && FAIL=$((FAIL+1))
echo "────────────────────────────────────────────"
echo -e "  ${GREEN}PASS: $PASS${NC}  |  ${RED}FAIL: $FAIL${NC}"
[ "$FAIL" -eq 0 ]
