#!/usr/bin/env bash
# Hermes Agent (Nous Research) with its official installer; it asks its own setup questions.
set -euo pipefail
command -v hermes >/dev/null 2>&1 && { echo "Hermes is already installed."; exit 0; }
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
