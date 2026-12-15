#!/usr/bin/env bash
# Fuse Altium library tool: installer for macOS.   curl -fsSL https://raw.githubusercontent.com/Mohit4Fuse/fuse-altium-library-install/main/install.sh | bash
# Safe to re-run: it installs what is missing, updates the rest, then runs `lib doctor`.
# Contains no library content and no keys: the library and the team Mouser key come from the private repo after login.
set -euo pipefail
REPO="Mohit4Fuse/fuse-altium-library"
DEST="${FUSE_LIB_DIR:-$HOME/Fuse/Component_Library}"
step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

step "Homebrew, git, GitHub CLI"
if ! have brew; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
fi
have git || brew install git
have gh  || brew install gh

step "GitHub login (opens the browser)"
gh auth status -h github.com >/dev/null 2>&1 || gh auth login -h github.com -p https -w
gh auth setup-git
if ! gh repo view "$REPO" >/dev/null 2>&1; then
  echo "No access to $REPO yet. Ask the librarian for an invite, accept it at https://github.com/$REPO/invitations, then run this again."
  exit 1
fi

step "Library -> $DEST"
if [ -d "$DEST/.git" ]; then git -C "$DEST" pull --ff-only; else mkdir -p "$(dirname "$DEST")"; gh repo clone "$REPO" "$DEST"; fi

step "uv and Python packages"
have uv || curl -LsSf https://astral.sh/uv/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
(cd "$DEST" && uv sync)

step "Claude Code"
have claude || curl -fsSL https://claude.ai/install.sh | bash
export PATH="$HOME/.local/bin:$PATH"
claude auth status 2>/dev/null | grep -q '"loggedIn": true' || claude auth login

step "Team Mouser key"
if [ ! -s "$HOME/.mouser_key" ]; then
  ( umask 077; gh variable get MOUSER_API_KEY -R "$REPO" > "$HOME/.mouser_key" ) && echo "saved to ~/.mouser_key (not shown)"
fi

step "lib command"
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/lib" <<LAUNCH
#!/usr/bin/env bash
exec uv run -q --project "$DEST" python -I "$DEST/_tools/lib.py" "\$@"
LAUNCH
chmod +x "$HOME/.local/bin/lib"
for rc in "$HOME/.zshrc" "$HOME/.bash_profile"; do
  grep -qs 'HOME/.local/bin' "$rc" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$rc"
done

step "Altium"
"$HOME/.local/bin/lib" setup

step "Check"
"$HOME/.local/bin/lib" doctor || true
cat <<MSG

Done. Open a new terminal, then:
  lib doctor --full      slow checks (Notion standard, Mouser, an Altium round-trip)
  lib new <MPN>          make a library part (Claude follows the strict process)
One-time: connect Notion at claude.ai > Settings > Connectors (the library standard lives there).
MSG
