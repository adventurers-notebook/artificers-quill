#!/bin/sh
set -eu

DRY_RUN=0
if [ "${1-}" = "-n" ] || [ "${1-}" = "--dry-run" ]; then
  DRY_RUN=1
fi

remove_path() {
  target="$1"
  if [ -e "$target" ] || [ -L "$target" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      printf '[dry-run] remove %s\n' "$target"
    else
      rm -rf "$target"
      printf 'removed %s\n' "$target"
    fi
  fi
}

# Remove HTML and PDF outputs corresponding to Markdown sources (plus README.html if built)
for md in *.md; do
  [ -f "$md" ] || continue
  base="${md%.md}"
  remove_path "${base}.html"
  if [ "$md" != "README.md" ]; then
    remove_path "${base}.pdf"
  fi
done
remove_path "README.html"

# Remove common LaTeX / Pandoc auxiliary artifacts in project root
for ext in aux log out toc fls fdb_latexmk synctex.gz nav snm vrb xdv bbl blg idx ind ilg; do
  for auxfile in *."$ext"; do
    [ -e "$auxfile" ] || continue
    remove_path "$auxfile"
  done
done

# Remove temporary debug artifacts created under /tmp if present
for tmpfile in /tmp/debug.tex /tmp/debug.aux /tmp/debug.log /tmp/debug.pdf /tmp/adventure.tex /tmp/adventure.aux /tmp/adventure.log /tmp/adventure.pdf; do
  remove_path "$tmpfile"
done