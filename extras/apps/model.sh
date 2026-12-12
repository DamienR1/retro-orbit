#!/usr/bin/env bash
# Download a starter model for Ollama (qwen3:8b, about 5 GB).
set -euo pipefail
command -v ollama >/dev/null 2>&1 || bash "$(dirname "$0")/ollama.sh"
for _ in 1 2 3 4 5 6 7 8 9 10; do ollama list >/dev/null 2>&1 && break; sleep 1; done   # service just started
ollama pull qwen3:8b
