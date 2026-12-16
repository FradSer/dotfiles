#!/bin/zsh

set -euo pipefail

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

print_header()  { echo -e "\n${CYAN}${BOLD}==> $1${NC}\n"; }
print_step()    { echo -e "${YELLOW}${BOLD}  -> $1${NC}"; }
print_success() { echo -e "${GREEN}${BOLD}  ok $1${NC}"; }
print_error()   { echo -e "${RED}${BOLD} err $1${NC}"; }
print_info()    { echo -e "${BLUE}${BOLD}    $1${NC}"; }

echo -e "${CYAN}${BOLD}🚀 Starting environment bootstrap...${NC}"

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

# ==========================================
# 0. Prerequisites
# ==========================================
print_header "🔧 Prerequisites"

# Check Xcode Command Line Tools
if ! xcode-select -p >/dev/null 2>&1; then
  print_step "Installing Xcode Command Line Tools..."
  xcode-select --install
  print_info "Please click Install in the dialog, then press Enter"
  read -r
  while ! xcode-select -p >/dev/null 2>&1; do
    sleep 2
  done
fi
print_success "Xcode CLT ready"

# ==========================================
# 1. Homebrew
# ==========================================
print_header "🍺 Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  print_step "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
  print_success "Homebrew already installed"
fi

# Load brew into current shell session
if [[ -x "/opt/homebrew/bin/brew" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x "/usr/local/bin/brew" ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

if ! command -v brew >/dev/null 2>&1; then
  print_error "Homebrew not found in PATH after install"
  exit 1
fi

# ==========================================
# 2. Homebrew Packages
# ==========================================
print_header "📦 Homebrew Packages"
BREWFILE_PATH="$REPO_DIR/Brewfile"
if [[ ! -f "$BREWFILE_PATH" ]]; then
  print_error "Brewfile not found at $BREWFILE_PATH"
  exit 1
fi
brew bundle --file="$BREWFILE_PATH"
print_success "Brew packages synced"

# Encrypted secrets are applied by chezmoi, so the key must exist first.
if ! gpg --list-secret-keys A38569A09EC38E02 >/dev/null 2>&1; then
  print_error "GPG secret key A38569A09EC38E02 is required before chezmoi apply"
  print_info "Import it with: gpg --import /path/to/private-key.asc"
  exit 1
fi

# ==========================================
# 3. Dotfiles (chezmoi)
# ==========================================
print_header "📁 Dotfiles (chezmoi)"
CHEZMOI_REPO="https://github.com/FradSer/dotfiles.git"
if command -v chezmoi >/dev/null 2>&1; then
  chezmoi init "$CHEZMOI_REPO" --apply
else
  sh -c "$(curl -fsLS get.chezmoi.io)" -- init "$CHEZMOI_REPO" --apply
fi
print_success "Dotfiles applied"

# ==========================================
# 4. Workspace
# ==========================================
print_header "🏗️ Workspace"
mkdir -p "$HOME/Developer/FradSer"
print_success "$HOME/Developer/FradSer created"

# ==========================================
# 5. Git
# ==========================================
print_header "🔧 Git"
git config --global user.name  "Frad LEE"
git config --global user.email "fradser@gmail.com"
git config --global core.excludesfile "$HOME/.gitignore_global"
git config --global init.defaultBranch main
git config --global tag.gpgsign true
git config --global http.lowSpeedLimit 0
git config --global http.lowSpeedTime 999999
git config --global http.postBuffer 524288000
if command -v delta >/dev/null 2>&1; then
  git config --global core.pager delta
  git config --global interactive.diffFilter "delta --color-only"
  git config --global delta.navigate true
fi
if command -v git-lfs >/dev/null 2>&1; then
  git lfs install --skip-repo >/dev/null
fi
GPG_SIGNING_KEY="A38569A09EC38E02"
if gpg --list-secret-keys "$GPG_SIGNING_KEY" >/dev/null 2>&1; then
  git config --global user.signingkey "$GPG_SIGNING_KEY"
  git config --global commit.gpgsign true
else
  print_info "GPG key $GPG_SIGNING_KEY is not imported: commit signing stays off until it is (rerun this script)"
fi
print_success "Git configured"

# ==========================================
# 6. GPG
# ==========================================
print_header "GPG"
GNUPG_DIR="$HOME/.gnupg"
GPG_AGENT_CONF="$GNUPG_DIR/gpg-agent.conf"
mkdir -p "$GNUPG_DIR"
chmod 700 "$GNUPG_DIR"

PINENTRY_PATH="$(which pinentry-mac)"
if [[ -n "$PINENTRY_PATH" ]]; then
  if ! grep -q "pinentry-program" "$GPG_AGENT_CONF" 2>/dev/null; then
    echo "pinentry-program $PINENTRY_PATH" >> "$GPG_AGENT_CONF"
    print_success "pinentry-mac configured"
  else
    print_success "pinentry-mac already configured"
  fi
  killall gpg-agent 2>/dev/null || true
  print_success "gpg-agent restarted"
else
  print_error "pinentry-mac not found"
fi

# ==========================================
# 7. Node.js via mise
# ==========================================
print_header "🟢 Node.js (mise)"
if ! command -v mise >/dev/null 2>&1; then
  print_error "mise not found — ensure Brewfile was applied"
  exit 1
fi

eval "$(mise activate zsh --shims)"

print_step "Installing Node.js LTS..."
mise use -g node@lts
print_success "Node.js $(node -v) ready"

print_step "Installing pnpm..."
if command -v corepack >/dev/null 2>&1; then
  corepack enable pnpm
else
  # Node.js 25 and newer no longer ship Corepack.
  npm install -g pnpm
fi
mise reshim
print_success "pnpm $(pnpm -v) enabled"

# ==========================================
# 8. Bun
# ==========================================
print_header "🍞 Bun"
if ! command -v bun >/dev/null 2>&1; then
  print_step "Installing Bun..."
  curl -fsSL https://bun.sh/install | bash
  export PATH="$HOME/.bun/bin:$PATH"
  print_success "Bun installed"
else
  print_success "bun $(bun --version) found"
fi

# ==========================================
# 9. uv (Python)
# ==========================================
print_header "⚡ uv (Python)"
if ! command -v uv >/dev/null 2>&1; then
  print_step "Installing uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
  print_success "uv installed"
else
  print_success "$(uv --version) found"
fi

# ==========================================
# 10. AI Coding Agents
# ==========================================
# Make user-local CLI install locations visible to this bootstrap run.
export PATH="$HOME/.local/bin:$HOME/.amp/bin:$PATH"

print_header "🤖 AI Coding Agents"

# Optional agent CLIs from their official installers: command, URL, installer
# shell, display name.
install_agent() {
  local name="$1" url="$2" shell="$3" label="${4:-$1}"
  if command -v "$name" >/dev/null 2>&1; then
    print_success "$name found"
    return
  fi
  print_step "Installing $label..."
  if curl -fsSL "$url" | "$shell" 2>/dev/null; then
    print_success "$name installed"
  else
    print_info "$label failed (optional, skipping)"
  fi
}

install_agent amp      https://ampcode.com/install.sh            bash
install_agent opencode https://opencode.ai/install               bash
install_agent pi       https://pi.dev/install.sh                 sh
install_agent claude   https://claude.ai/install.sh              bash
install_agent gemini   https://antigravity.google/cli/install.sh bash 'Gemini CLI'
install_agent codex    https://chatgpt.com/codex/install.sh      sh   'Codex'

# ==========================================
# 11. T3 Code settings
# ==========================================
print_header "🧭 T3 Code"
if [[ -f "$HOME/.t3/userdata/settings.json" ]]; then
  zsh "$REPO_DIR/t3/t3-settings.zsh" import
else
  print_info "T3 Code has not run on this Mac yet; start it once, then run: zsh t3/t3-settings.zsh import"
fi

# ==========================================
# Done
# ==========================================
echo -e "\n${GREEN}${BOLD}🎉 Bootstrap complete.${NC}"
echo -e "${YELLOW}Run ${BOLD}source ~/.zshrc${NC}${YELLOW} or restart your terminal to apply changes.${NC}\n"
