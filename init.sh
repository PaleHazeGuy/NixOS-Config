#!/usr/bin/env bash
set -euo pipefail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
nix=(nix --extra-experimental-features "nix-command flakes")

"${nix[@]}" build --no-link "$dir#config-controller"

"${nix[@]}" profile remove config-controller >/dev/null 2>&1 || true
"${nix[@]}" profile install "$dir#config-controller"

echo "installed, run: nxc"
