# syntax=docker/dockerfile:1
FROM mcr.microsoft.com/devcontainers/javascript-node:24-trixie

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG DEBIAN_FRONTEND=noninteractive
ARG TZ=UTC

ENV TZ=${TZ} \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    EDITOR=nvim \
    VISUAL=nvim \
    PAGER=less \
    TERM=xterm-256color \
    HISTSIZE=100000 \
    HISTFILESIZE=200000 \
    npm_config_prefix=/home/node/.local \
    PNPM_HOME=/home/node/.local \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    RUSTUP_HOME=/opt/rustup \
    CARGO_HOME=/opt/cargo \
    PATH=/home/node/.local/bin:/opt/cargo/bin:${PATH}

# hadolint ignore=DL3008
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      chromium \
      chromium-driver \
      chromium-sandbox \
      cmake \
      curl \
      dnsutils \
      fd-find \
      fonts-dejavu-core \
      fonts-liberation \
      fonts-noto-color-emoji \
      fzf \
      git-lfs \
      iputils-ping \
      jq \
      moreutils \
      netcat-openbsd \
      neovim \
      pipx \
      pkg-config \
      poppler-utils \
      python3 \
      python3-dev \
      python3-pip \
      python3-venv \
      ripgrep \
      shellcheck \
      sqlite3 \
      tmux \
      traceroute \
      yq \
      zsh \
 && ln -sf "$(command -v fdfind)" /usr/local/bin/fd \
 && rm -rf /var/lib/apt/lists/*

# Third-party repos: GitHub CLI (current gh) and Docker CE (engine + buildx + compose)
# hadolint ignore=DL3008
RUN install -m0755 -d /etc/apt/keyrings \
 && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
 && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
 && printf 'deb [arch=%s signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\n' \
      "$(dpkg --print-architecture)" > /etc/apt/sources.list.d/github-cli.list \
 && curl -fsSL https://download.docker.com/linux/debian/gpg \
      -o /etc/apt/keyrings/docker.asc \
 && chmod go+r /etc/apt/keyrings/docker.asc \
 && printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable\n' \
      "$(dpkg --print-architecture)" > /etc/apt/sources.list.d/docker.list \
 && printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d \
 && chmod +x /usr/sbin/policy-rc.d \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      gh \
      docker-ce \
      docker-ce-cli \
      containerd.io \
      docker-buildx-plugin \
      docker-compose-plugin \
      crun \
      fuse-overlayfs \
      passt \
      podman \
      slirp4netns \
      uidmap \
 && rm -f /usr/sbin/policy-rc.d \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd -f -r docker \
 && usermod -aG docker node

# Preserve existing node mappings, allocating unused ranges when needed.
COPY scripts/subid-range.awk /tmp/subid-range.awk
RUN set -e; for kind in uid gid; do \
      file="/etc/sub${kind}"; \
      touch "$file"; \
      if [[ "$kind" == uid ]]; then accounts=/etc/passwd; else accounts=/etc/group; fi; \
      start="$(awk -v node_id="$(id -u node)" -f /tmp/subid-range.awk "$file" "$accounts")"; \
      if [[ "$start" != existing ]]; then \
        if [[ "$kind" == uid ]]; then \
          usermod --add-subuids "$start-$((start + 65535))" node; \
        else \
          usermod --add-subgids "$start-$((start + 65535))" node; \
        fi; \
      fi; \
    done; \
    rm /tmp/subid-range.awk; \
    install -d -o node -g node /home/node/.config /home/node/.config/containers; \
    printf '[storage]\ndriver = "vfs"\n' > /home/node/.config/containers/storage.conf; \
    chown node:node /home/node/.config/containers/storage.conf

# npm globals land in the node user's home so agents can install their own too
# hadolint ignore=DL3016
RUN npm install -g \
      typescript \
      typescript-language-server \
      vscode-langservers-extracted \
      pyright \
      bash-language-server \
      yaml-language-server \
      prettier \
      pnpm \
      npm-check-updates \
      @playwright/test \
 && chown -R node:node /home/node/.local

RUN curl -LsSf https://astral.sh/uv/install.sh \
      | env UV_INSTALL_DIR=/usr/local/bin INSTALLER_NO_MODIFY_PATH=1 sh \
 && UV_TOOL_DIR=/opt/uv/tools UV_TOOL_BIN_DIR=/usr/local/bin uv tool install ruff \
 && chown -R node:node /opt/uv

RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
      | sh -s -- -y --default-toolchain stable --profile minimal \
          -c clippy -c rustfmt -c rust-analyzer --no-modify-path \
 && chown -R node:node /opt/rustup /opt/cargo

RUN /home/node/.local/bin/playwright install --with-deps chromium \
 && chmod -R a+rX /ms-playwright

# hadolint ignore=DL3008,SC2016
RUN git config --system safe.directory '*' \
 && git lfs install --system \
 && printf '%s\n' \
      '# devbox shell environment' \
      '[ -d "$HOME/.local/bin" ] && PATH="$HOME/.local/bin:$PATH"' \
      'export PATH' \
      'command -v shopt >/dev/null 2>&1 && shopt -s histappend cmdhist' \
      'true' \
      > /etc/profile.d/devbox.sh \
 && mkdir -p /workspace \
 && chown node:node /workspace

COPY --chmod=0755 scripts/smoke.sh /usr/local/bin/smoke
COPY --chmod=0755 scripts/start-dind.sh /usr/local/bin/start-dind

WORKDIR /workspace
USER node
CMD ["bash"]
