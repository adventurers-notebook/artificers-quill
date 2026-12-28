#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)"
CLI="${AQ_CLI:-$REPO_ROOT/bin/artificers-quill}"
TMP_OUT="$(mktemp -d)"
trap 'rm -rf "$TMP_OUT"' EXIT

echo "[1/6] Checking CLI metadata..."
"$CLI" --version | grep -q "artificers-quill"
"$CLI" --help >/dev/null 2>&1

echo "[2/6] Testing file-to-file PDF conversion (the_crypt_of_the_lua_sorcerer.md)..."
"$CLI" "$REPO_ROOT/the_crypt_of_the_lua_sorcerer.md" -o "$TMP_OUT/crypt.pdf"
[ -s "$TMP_OUT/crypt.pdf" ]
head -c 5 "$TMP_OUT/crypt.pdf" | grep -q "%PDF-"

echo "[3/6] Testing stdin-to-stdout PDF conversion (letter, print bg, toc)..."
cat "$REPO_ROOT/tests/fixtures/minimal_cloud_sample.md" \
  | "$CLI" -i - -o - -f pdf --papersize letter --bg print --toc \
  > "$TMP_OUT/stdin.pdf"
[ -s "$TMP_OUT/stdin.pdf" ]
head -c 5 "$TMP_OUT/stdin.pdf" | grep -q "%PDF-"

echo "[4/6] Testing env-var-driven cloud mode..."
AQ_INPUT="$REPO_ROOT/tests/fixtures/minimal_cloud_sample.md" \
AQ_OUTPUT="$TMP_OUT/cloud.pdf" \
AQ_FORMAT="pdf" \
AQ_THEME_COLOR="PhbMauve" \
  "$CLI"
[ -s "$TMP_OUT/cloud.pdf" ]
head -c 5 "$TMP_OUT/cloud.pdf" | grep -q "%PDF-"

echo "[5/6] Testing HTML output and .md -> .html link rewriting..."
"$CLI" "$REPO_ROOT/chapter1.md" -f html -o "$TMP_OUT/chapter1.html"
grep -q "index.html" "$TMP_OUT/chapter1.html"

echo "[6/6] Testing LaTeX output environments..."
"$CLI" "$REPO_ROOT/tests/fixtures/minimal_cloud_sample.md" -f tex -o "$TMP_OUT/sample.tex"
grep -q '\\begin{DndReadAloud}' "$TMP_OUT/sample.tex"
grep -q '\\begin{DndSidebar}' "$TMP_OUT/sample.tex"
grep -q '\\begin{DndComment}' "$TMP_OUT/sample.tex"
grep -q '\\begin{DndMonster}' "$TMP_OUT/sample.tex"
grep -q '\\begin{DndTable}' "$TMP_OUT/sample.tex"

echo "All verification checks passed."
