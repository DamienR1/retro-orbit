#!/usr/bin/env bash
# Claude Code with Anthropic's official installer (into ~/.local/bin); run `claude` to sign in.
set -euo pipefail
command -v claude >/dev/null 2>&1 && { echo "Claude Code is already installed."; exit 0; }
curl -fsSL https://claude.ai/install.sh | bash
