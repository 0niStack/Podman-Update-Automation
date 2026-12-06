#!/usr/bin/env bash
# Enable the Podman API socket (rootless by default, use --root for rootful)
set -euo pipefail

if [[ "${1:-}" == "--root" ]]; then
  sudo systemctl enable --now podman.socket
  echo "Socket: /run/podman/podman.sock"
else
  systemctl --user enable --now podman.socket
  # keep user services alive after logout
  loginctl enable-linger "$USER" || true
  echo "Socket: /run/user/$(id -u)/podman/podman.sock"
fi
