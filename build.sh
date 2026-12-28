#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
CLI="$SCRIPT_DIR/bin/artificers-quill"

build_site() {
  local index_file="$1"
  if [ ! -f "$index_file" ]; then
    echo "Error: index file '$index_file' not found." >&2
    exit 1
  fi

  for f in *.md; do
    [ -f "$f" ] || continue
    [ "$f" = "README.md" ] && continue
    pandoc "$f" -s --css theme.css --lua-filter=links.lua -o "${f%.md}.html"
  done

  local pdf_source=""
  case "$index_file" in
    *en*)
      for candidate in "adventure_en.md" "the_crypt_of_the_lua_sorcerer.md" "adventure.md"; do
        if [ -f "$candidate" ]; then
          pdf_source="$candidate"
          break
        fi
      done
      ;;
    *)
      for candidate in "adventure.md" "adventure_en.md" "the_crypt_of_the_lua_sorcerer.md"; do
        if [ -f "$candidate" ]; then
          pdf_source="$candidate"
          break
        fi
      done
      ;;
  esac

  if [ -n "$pdf_source" ]; then
    "$CLI" "$pdf_source" -o "${pdf_source%.md}.pdf"
  fi
}

# No arguments: build full site + default adventure PDF
if [ $# -eq 0 ]; then
  build_site "index.md"
  exit 0
fi

# Flag-style invocation: delegate directly to artificers-quill CLI
case "$1" in
  -*)
    exec "$CLI" "$@"
    ;;
esac

INPUT_FILE="$1"
if [ ! -f "$INPUT_FILE" ]; then
  echo "Error: input file '$INPUT_FILE' not found." >&2
  exit 1
fi

# Single positional argument
if [ $# -eq 1 ]; then
  case "$(basename "$INPUT_FILE")" in
    index*.md)
      build_site "$INPUT_FILE"
      ;;
    *)
      "$CLI" "$INPUT_FILE" -f html -o "${INPUT_FILE%.*}.html"
      "$CLI" "$INPUT_FILE" -f pdf -o "${INPUT_FILE%.*}.pdf"
      ;;
  esac
  exit 0
fi

# Two or more positional arguments: <input.md> <output_file> [extra CLI flags...]
OUTPUT_FILE="$2"
shift 2

FORMAT="pdf"
case "$OUTPUT_FILE" in
  *.html|*.htm) FORMAT="html" ;;
  *.tex)        FORMAT="tex" ;;
  *.pdf)        FORMAT="pdf" ;;
esac

exec "$CLI" "$INPUT_FILE" -o "$OUTPUT_FILE" -f "$FORMAT" "$@"
