#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
    pandoc \
    lua5.4 \
    texlive-latex-base \
    texlive-latex-recommended \
    texlive-latex-extra \
    texlive-fonts-recommended \
    texlive-fonts-extra \
    lmodern \
    latexmk \
    poppler-utils \
    git

TEXMF_LATEX="$(kpsewhich -var-value TEXMFHOME)/tex/latex"
mkdir -p "$TEXMF_LATEX"

if [ ! -d "$TEXMF_LATEX/dnd/.git" ]; then
    git clone --depth=1 https://github.com/rpgtex/DND-5e-LaTeX-Template.git "$TEXMF_LATEX/dnd"
else
    git -C "$TEXMF_LATEX/dnd" pull --ff-only
fi

mktexlsr "$(kpsewhich -var-value TEXMFHOME)" >/dev/null 2>&1 || true

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -f "$REPO_ROOT/bin/artificers-quill" ]; then
    chmod +x "$REPO_ROOT/bin/artificers-quill"
    sudo ln -sf "$REPO_ROOT/bin/artificers-quill" /usr/local/bin/artificers-quill
fi