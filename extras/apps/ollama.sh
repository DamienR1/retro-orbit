#!/usr/bin/env bash
# Ollama, with the build that matches the GPU (CUDA for NVIDIA, ROCm for AMD, CPU otherwise); starts the service.
set -euo pipefail
# GPU makers from /sys (lspci isn't on a base install): 10de NVIDIA, 1002 AMD; display controllers only
gpu=""; for v in /sys/bus/pci/devices/*/vendor; do case "$(cat "${v%vendor}class")" in 0x03*) gpu+=" $(cat "$v")" ;; esac; done
if [[ "$gpu" == *0x10de* ]]; then pkg=ollama-cuda
elif [[ "$gpu" == *0x1002* ]]; then pkg=ollama-rocm
else pkg=ollama; fi
echo "Installing $pkg"
sudo pacman -S --needed --noconfirm "$pkg"
sudo systemctl enable --now ollama.service
