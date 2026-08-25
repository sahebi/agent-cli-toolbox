# Combined toolbox image for container-use.
# One image, every headless/API-key-capable CLI agent installed side by side.
# Rebuild deliberately (docker build --no-cache) when you want to pull newer CLI versions.

FROM node:22-bookworm-slim

ARG GEMINI_CLI_VERSION=latest
ARG KILO_VERSION=latest
ARG OPENCODE_VERSION=latest
ARG CLAUDE_CODE_VERSION=latest
ARG CODEX_VERSION=latest
ARG COPILOT_VERSION=latest
# Empty = latest on PyPI. Set to a pinned version (e.g. 0.79.0) to lock it.
ARG AIDER_VERSION=

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates git jq ripgrep curl unzip \
       python3 python3-pip python3-venv \
    && rm -rf /var/lib/apt/lists/*

# npm-installable CLI agents (all support headless auth via API key / token env var)
RUN npm install --global \
      "@google/gemini-cli@${GEMINI_CLI_VERSION}" \
      "@kilocode/cli@${KILO_VERSION}" \
      "opencode-ai@${OPENCODE_VERSION}" \
      "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
      "@openai/codex@${CODEX_VERSION}" \
      "@github/copilot@${COPILOT_VERSION}" \
    && npm cache clean --force

# Aider (Python-based)
RUN pip install --no-cache-dir --break-system-packages "aider-chat${AIDER_VERSION:+==${AIDER_VERSION}}"

RUN useradd --create-home --uid 10001 --shell /bin/bash agent \
    && mkdir -p /workspace \
    && chown -R agent:agent /workspace /home/agent

USER agent
WORKDIR /workspace

ENV HOME=/home/agent \
    PATH=/home/agent/.local/bin:${PATH} \
    NO_UPDATE_NOTIFIER=1 \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    OPENCODE_DISABLE_AUTOUPDATE=true

# Kiro CLI — official installer, must run as the target user (installs into $HOME).
# Kiro auth is device-code/browser based (AWS Builder ID), not a plain API key:
# do a one-time interactive login via `container-use terminal <env-id>` -> `kiro-cli login`,
# the resulting token persists in this environment's container state.
RUN curl -fsSL https://cli.kiro.dev/install | bash

CMD ["bash"]
