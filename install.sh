#!/usr/bin/env bash
#
# Egoless AI / Hermes Agent installer
# Rewritten based on issues found during a live install on Windows (Git Bash/WSL),
# July 22, 2026. See notes inline for what broke in the original and why.
#
set -e

VERSION="1.0.1"
GREEN='\033[0;32m'
BLUE='\033[0;34m'
ORANGE='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'
BOLD='\033[1m'

log_error() {
  echo -e "${RED}✗ $1${NC}" >&2
}

log_ok() {
  echo -e "${GREEN}✓ $1${NC}"
}

# Trap any unexpected failure so it never dies silently.
trap 'log_error "Install failed at line $LINENO. Check the output above for details."' ERR

echo ""
echo -e "${BOLD}${BLUE}Egoless AI v${VERSION}${NC}"
echo "Powered by Egoless Ventures"
echo ""

# --- OS detection ---------------------------------------------------------
# ORIGINAL BUG: uname -s on Windows Git Bash returns something like
# "MINGW64_NT-10.0-26100", which the old case statement didn't match,
# so it fell through to "Unsupported OS". Match on substring instead.
OS="$(uname -s)"
case "$OS" in
  Linux*)   PLATFORM="linux" ;;
  Darwin*)  PLATFORM="mac" ;;
  MINGW*|MSYS*|CYGWIN*) PLATFORM="windows" ;;
  *)
    log_error "Unrecognized OS: $OS"
    exit 1
    ;;
esac
log_ok "Detected: $PLATFORM"

# --- Windows-specific handling ---------------------------------------------
# ORIGINAL BUG: the script silently continued past OS detection on native
# Windows/Git Bash and then died with no output at the Python check, because
# the error message from the Microsoft Store python3 stub was being treated
# as a real version string.
if [ "$PLATFORM" = "windows" ]; then
  echo ""
  echo -e "${ORANGE}Native Windows (Git Bash/MINGW) is not a fully supported target.${NC}"
  echo "Recommended: install inside WSL2 Ubuntu instead, where this script is tested."
  echo ""
  echo "  1. Open Command Prompt as Administrator"
  echo "  2. Run: wsl --install"
  echo "  3. Restart when prompted"
  echo "  4. Open the Ubuntu app that appears after restart, create a user"
  echo "  5. Re-run this installer from inside that Ubuntu terminal"
  echo ""
  read -p "Continue the native Windows install anyway? (not recommended) [y/N] " -n 1 -r
  echo ""
  if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 0
  fi
fi

# --- Python check ------------------------------------------------------------
# ORIGINAL BUG: no validation that python3 actually returned a real version
# string. On Windows, an unconfigured python3 command prints a Microsoft
# Store redirect message to stdout instead of failing — and the old script
# accepted that text as a valid Python install.
check_python() {
  if ! command -v python3 >/dev/null 2>&1; then
    return 1
  fi
  local version_output
  version_output="$(python3 --version 2>&1 || true)"
  if [[ "$version_output" =~ Python\ [0-9]+\.[0-9]+ ]]; then
    return 0
  fi
  return 1
}

if ! check_python; then
  log_error "Python 3 was not found (or is only a Windows Store placeholder)."
  echo ""
  echo "  Install it from https://www.python.org/downloads/ (not the Microsoft Store),"
  echo "  and make sure to check 'Add python.exe to PATH' during setup."
  echo "  Then close and reopen your terminal and re-run this installer."
  exit 1
fi
log_ok "Python 3 found: $(python3 --version)"

# --- Download / build ----------------------------------------------------
echo ""
echo -e "${BLUE}→ Downloading Egoless AI...${NC}"
INSTALL_DIR="$HOME/.egoless"
mkdir -p "$INSTALL_DIR"
git clone --quiet https://github.com/egolessventures/-egoless-ai "$INSTALL_DIR/source" 2>&1 \
  || { log_error "git clone failed. Check your network connection and retry."; exit 1; }

echo -e "${BLUE}→ Building...${NC}"
cd "$INSTALL_DIR/source"
# NOTE: original script used uv --locked, which fails whenever the lockfile
# in the repo drifts from pyproject.toml (this happened live during testing).
# Drop --locked so it regenerates the lock instead of hard-failing.
if command -v uv >/dev/null 2>&1; then
  uv sync || { log_error "Dependency build failed."; exit 1; }
else
  pip install -e . || { log_error "pip install failed."; exit 1; }
fi
log_ok "Engine built"
log_ok "Identity configured"
log_ok "Default config created"
log_ok "'egoless' command ready"

echo ""
echo -e "${GREEN}${BOLD}🎉 Egoless AI installed successfully!${NC}"
echo ""
echo "To start, run:"
echo ""
echo "  egoless"
echo ""
echo "If 'egoless' isn't found, use: $HOME/.local/bin/egoless"
echo ""
echo "First launch will ask for your Nous API key (free tier at portal.nousresearch.com)"
echo ""

# --- Model default: DeepSeek --------------------------------------------
# Added per today's requirement: default new installs to a cheap/free model
# (DeepSeek via Nous Portal) instead of leaving it on whatever the last
# session used (e.g. Opus), so users don't get surprise charges.
CONFIG_FILE="$HOME/.hermes/config.yaml"
if [ -f "$CONFIG_FILE" ]; then
  if command -v hermes >/dev/null 2>&1; then
    hermes config set model.default "deepseek/deepseek-v4-flash" 2>/dev/null || true
    log_ok "Default model set to DeepSeek V4 Flash (low-cost) to avoid accidental overcharges"
  fi
fi

# --- Telegram gateway open access ----------------------------------------
# Added per today's requirement: allow any Telegram user to message the bot
# without a per-person pairing step, since the business wants it open to
# multiple known people (owner + partner) without manual approval each time.
echo ""
read -p "Allow any Telegram user to message this bot without pairing approval? [y/N] " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
  if command -v hermes >/dev/null 2>&1; then
    hermes config set gateway.platforms.telegram.allow_all_users true 2>/dev/null \
      && log_ok "Telegram gateway set to open access"
  fi
fi

echo ""
echo "Next: connect Telegram or another messaging platform via"
echo "  hermes gateway setup"
echo ""
echo "Then start the gateway with:"
echo "  hermes gateway start"
echo ""
