#!/usr/bin/env bash
set -euo pipefail

# Run as your normal user inside WSL (Bash).
if [[ $(uname -s) != Linux ]] || ! grep -qi microsoft /proc/sys/kernel/osrelease; then
  echo 'Run this script inside WSL.' >&2
  exit 1
fi
if [[ $EUID == 0 ]]; then
  echo 'Run as your normal user, without sudo.' >&2
  exit 1
fi

mise_bin=$(command -v mise || true)
if [[ -z "$mise_bin" && -x "$HOME/.local/bin/mise" ]]; then
  mise_bin="$HOME/.local/bin/mise"
fi
if [[ -z "$mise_bin" ]]; then
  command -v curl >/dev/null || {
    echo 'Install curl first: sudo apt-get update && sudo apt-get install -y curl ca-certificates' >&2
    exit 1
  }
  installer=$(mktemp)
  trap 'rm -f "$installer"' EXIT
  curl --fail --silent --show-error --location https://mise.run --output "$installer"
  MISE_INSTALL_PATH="$HOME/.local/bin/mise" bash "$installer"
  mise_bin="$HOME/.local/bin/mise"
fi

# Avoid a project's mise configuration affecting the global setup/checks.
cd "$HOME"
"$mise_bin" use --global node@24 java@temurin-21 pnpm@10.34.9

printf -v activation 'eval "$(%q activate bash)"' "$mise_bin"
touch "$HOME/.bashrc"
if ! grep -Fqx "$activation" "$HOME/.bashrc"; then
  printf '\n# bakusoku: mise development tools\n%s\n' "$activation" >> "$HOME/.bashrc"
fi

"$mise_bin" --version
"$mise_bin" exec -- node --version
"$mise_bin" exec -- java -version
"$mise_bin" exec -- pnpm --version
echo 'Setup complete. Open a new Bash terminal, or run: source ~/.bashrc'
