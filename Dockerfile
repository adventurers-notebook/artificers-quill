FROM ubuntu:24.04

LABEL org.opencontainers.image.title="Artificer's Quill"
LABEL org.opencontainers.image.description="Convert Markdown (.md) into WotC-style D&D 5e adventures"
LABEL org.opencontainers.image.source="https://github.com/adventurers-notebook/artificers-quill"

ENV DEBIAN_FRONTEND=noninteractive \
    AQ_ASSETS_DIR=/opt/artificers-quill \
    AQ_FORMAT=pdf \
    AQ_PAPERSIZE=a4 \
    AQ_BG=full \
    AQ_LAYOUT=true

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    lmodern \
    lua5.4 \
    pandoc \
    texlive-fonts-extra \
    texlive-fonts-recommended \
    texlive-latex-base \
    texlive-latex-extra \
    texlive-latex-recommended \
    && rm -rf /var/lib/apt/lists/*

# Install rpgtex/DND-5e-LaTeX-Template system-wide so any container UID can use it
RUN mkdir -p /usr/local/share/texmf/tex/latex \
    && git clone --depth=1 https://github.com/rpgtex/DND-5e-LaTeX-Template.git /usr/local/share/texmf/tex/latex/dnd \
    && rm -rf /usr/local/share/texmf/tex/latex/dnd/.git \
    && mktexlsr /usr/local/share/texmf

WORKDIR /opt/artificers-quill
COPY bin/artificers-quill ./bin/artificers-quill
COPY dnd_pro.lua dnd-template.tex links.lua theme.css ./

RUN chmod +x /opt/artificers-quill/bin/artificers-quill \
    && ln -sf /opt/artificers-quill/bin/artificers-quill /usr/local/bin/artificers-quill

WORKDIR /work

ENTRYPOINT ["artificers-quill"]
