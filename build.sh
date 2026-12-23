#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
CLI="$SCRIPT_DIR/bin/artificers-quill"

INDEX_FILE="${1:-index.md}"
if [ ! -f "$INDEX_FILE" ]; then
  echo "Error: index file '$INDEX_FILE' not found." >&2
  exit 1
fi

for f in *.md; do
  [ -f "$f" ] || continue
  [ "$f" = "README.md" ] && continue
  pandoc "$f" -s --css theme.css --lua-filter=links.lua -o "${f%.md}.html"
done

PDF_SOURCE=""
case "$INDEX_FILE" in
  *en*)
    for candidate in "adventure_en.md" "the_crypt_of_the_lua_sorcerer.md" "adventure.md"; do
      if [ -f "$candidate" ]; then
        PDF_SOURCE="$candidate"
        break
      fi
    done
    ;;
  *)
    for candidate in "adventure.md" "adventure_en.md" "the_crypt_of_the_lua_sorcerer.md"; do
      if [ -f "$candidate" ]; then
        PDF_SOURCE="$candidate"
        break
      fi
    done
    ;;
esac

if [ -n "$PDF_SOURCE" ]; then
  "$CLI" "$PDF_SOURCE" -o "${PDF_SOURCE%.md}.pdf"
fi
