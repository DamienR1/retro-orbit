#!/usr/bin/env bash
# herdr core (hc) from its official installer: checks the release's sha256, installs into ~/.local/bin.
set -euo pipefail
command -v hc >/dev/null 2>&1 && hc --version 2>/dev/null | grep -q '^hc ' && { echo "herdr is already installed."; exit 0; }
curl -fsSL https://releases.herdr.dev/core/install.sh | sh
