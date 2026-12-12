#!/usr/bin/env bash
# Ollama, with the build that matches the GPU (CUDA for NVIDIA, ROCm for AMD, CPU otherwise); starts the service.
set -euo pipefail
gpu="$(lspci 2>/dev/null | grep -Ei 'vga|3d|display' || true)"
if grep -qi nvidia <<<"$gpu"; then pkg=ollama-cuda
elif grep -qiE 'amd|ati' <<<"$gpu"; then pkg=ollama-rocm
else pkg=ollama; fi
echo "Installing $pkg"
sudo pacman -S --needed --noconfirm "$pkg"
sudo systemctl enable --now ollama.service
