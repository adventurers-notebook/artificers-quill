# Artificer's Quill

A dockerized CLI and cloud-ready tool that converts Markdown (`.md`) adventure drafts into publication-grade D&D 5e adventures styled in Wizards of the Coast (WotC) layout conventions using Pandoc, Lua filters, and LaTeX (`rpgtex/DND-5e-LaTeX-Template`).

## Development Environment (Antigravity DevContainer)

All development is configured to run inside an **Antigravity-capable DevContainer**:

- **Configuration:** [`.devcontainer/devcontainer.json`](.devcontainer/devcontainer.json) (Ubuntu 24.04 base, `vscode` user, `Google.google-antigravity` extension, LaTeX Workshop, Lua, Markdown, and Makefile tools).
- **Bootstrap:** [`.devcontainer/setup.sh`](.devcontainer/setup.sh) installs `pandoc`, `lua5.4`, `texlive-*`, `lmodern`, `latexmk`, `poppler-utils`, clones `rpgtex/DND-5e-LaTeX-Template` into `$TEXMFHOME/tex/latex/dnd`, and links `bin/artificers-quill` to `/usr/local/bin/artificers-quill`.

Open the repository in VS Code / Antigravity and select **Reopen in Container** to get a ready-to-build environment.

---

## Markdown Authoring Conventions

Adventures use standard Pandoc Markdown with YAML frontmatter and fenced `:::` divs:

| Fenced Div Class | Attributes | Rendered WotC Element |
|---|---|---|
| `::: readaloud` | — | `DndReadAloud` boxed read-aloud text |
| `::: {.sidebar title="..."}` or `paperbox` | `title` | `DndSidebar` parchment callout box |
| `::: {.comment title="..."}` or `commentbox` | `title` | `DndComment` breakable DM note box |
| `::: {.monster name="..."}` | `name` (or `title`), optional `wide=true` | `DndMonster` stat block |
| `::: spell` | `title` or leading `#### Spell Name` | `DndComment` formatted spell block |
| `::: {.dndtable title="..."}` | `title` | `DndTable` alternating-row table |

Use `\pagebreak` for explicit page breaks (converted to `<div style="page-break-after: always;"></div>` in HTML). See [`the_crypt_of_the_lua_sorcerer.md`](the_crypt_of_the_lua_sorcerer.md) and [`tests/fixtures/minimal_cloud_sample.md`](tests/fixtures/minimal_cloud_sample.md) for complete examples.

---

## CLI Usage

```bash
# Convert a Markdown adventure to PDF (default: A4, full WotC background)
artificers-quill the_crypt_of_the_lua_sorcerer.md

# Custom output path, US Letter paper, printer-friendly background, and TOC
artificers-quill -i the_crypt_of_the_lua_sorcerer.md -o dist/crypt.pdf \
  --papersize letter --bg print --toc

# Convert to standalone HTML (rewrites .md links to .html)
artificers-quill index.md -f html -o dist/index.html

# Generate intermediate LaTeX
artificers-quill the_crypt_of_the_lua_sorcerer.md -f tex -o dist/crypt.tex

# Stream via stdin/stdout
cat tests/fixtures/minimal_cloud_sample.md | artificers-quill -i - -o - -f pdf > sample.pdf
```

### Project Helper Scripts

- `./build.sh [index.md]` — Builds HTML pages for all workspace `.md` files and renders the main adventure PDF.
- `./cleanup.sh [-n|--dry-run]` — Removes generated `.html`, `.pdf`, `.tex`, and LaTeX auxiliary files.

---

## Docker & Cloud Container Execution

Build the production image:

```bash
docker build -t artificers-quill:latest .
```

### Local Container Run (Volume Mount)

```bash
docker run --rm -v "$PWD:/work" artificers-quill:latest \
  the_crypt_of_the_lua_sorcerer.md -o out/adventure.pdf
```

### Non-Interactive Cloud / Serverless Execution

The container supports **stdin/stdout streaming** and **environment-variable configuration** (`AQ_INPUT`, `AQ_OUTPUT`, `AQ_FORMAT`, `AQ_PAPERSIZE`, `AQ_BG`, `AQ_LAYOUT`, `AQ_TOC`, `AQ_THEME_COLOR`):

```bash
# Pipe Markdown in, receive PDF bytes on stdout
docker run --rm -i artificers-quill:latest -i - -o - -f pdf < adventure.md > adventure.pdf

# Environment-variable driven batch job (e.g., Cloud Run Jobs / ECS / Kubernetes)
docker run --rm -v "$PWD:/work" \
  -e AQ_INPUT=/work/the_crypt_of_the_lua_sorcerer.md \
  -e AQ_OUTPUT=/work/out/adventure.pdf \
  -e AQ_PAPERSIZE=letter \
  -e AQ_BG=print \
  -e AQ_THEME_COLOR=PhbMauve \
  artificers-quill:latest
```

---

## Verification & CI

Run the automated verification suite locally:

```bash
./tests/verify.sh
```

GitHub Actions (`.github/workflows/ci.yml`) builds the production `Dockerfile` and runs `./tests/verify.sh` plus a `stdin`/`stdout` container smoke test on every push and pull request.
