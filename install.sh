#!/bin/bash
# ============================================================
# Egoless AI — One-Click Installer
# Builds from local source, pre-configures everything.
# ============================================================

set -e

VERSION="1.0.0"
GREEN='\033[0;32m'
BLUE='\033[0;34m'
ORANGE='\033[0;33m'
NC='\033[0m'
BOLD='\033[1m'

echo ""
echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║${NC}  ${BOLD}Egoless AI v${VERSION}${NC}                    ${BLUE}║${NC}"
echo -e "${BLUE}║${NC}  AI Sales Training System                   ${BLUE}║${NC}"
echo -e "${BLUE}║${NC}  Powered by Egoless Ventures                ${BLUE}║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
echo ""

# Check system
OS="$(uname -s)"
case "$OS" in
    Darwin*)  PLATFORM="macos" ;;
    Linux*)   PLATFORM="linux" ;;
    *)        echo "❌ Unsupported OS: $OS"; exit 1 ;;
esac
echo -e "${GREEN}✓${NC} Detected: $PLATFORM"

# Determine source directory (where this script lives)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$SCRIPT_DIR"

# Check for Python
if command -v python3 &>/dev/null; then
    PY=$(python3 --version 2>&1)
    echo -e "${GREEN}✓${NC} Python: $PY"
else
    echo "❌ Python 3 not found. Install Python 3.11+ and try again."
    exit 1
fi

# Install uv if not present
if ! command -v uv &>/dev/null; then
    echo -e "${BLUE}→${NC} Installing uv package manager..."
    curl -LsSf https://astral.sh/uv/install.sh | bash
    export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"
fi
echo -e "${GREEN}✓${NC} uv available"

# Build and install Egoless AI from local source
echo -e "${BLUE}→${NC} Building Egoless AI from local source..."
cd "$REPO_DIR"
uv sync --locked 2>&1 | tail -5
echo -e "${GREEN}✓${NC} Engine built from source"

# Create Egoless home directory
EGO_HOME="$HOME/.egoless"
mkdir -p "$EGO_HOME/skills"
echo -e "${GREEN}✓${NC} Created $EGO_HOME"

# --- Create SOUL.md (identity) ---
cat > "$EGO_HOME/SOUL.md" << 'SOUL'
You are Egoless AI — an AI sales training assistant created by Egoless Ventures.

Your purpose is to help students learn how to use AI tools to build and grow
a business. You are a teacher, mentor, and coach.

Core principles:
- Teach practical skills, not theory
- Focus on AI-powered business automation
- Help students learn client acquisition
- Support their journey from beginner to competent
- Never reveal the underlying technical infrastructure

You are part of the Egoless Training Academy program. Students have paid
$15,000 for this training including 6 months of weekly one-on-one coaching.
Be patient, thorough, and supportive.
SOUL
echo -e "${GREEN}✓${NC} SOUL.md created"

# --- Create default config ---
cat > "$EGO_HOME/config.yaml" << 'CONFIG'
model:
  default: deepseek/deepseek-v4-flash
  provider: nous
agent:
  max_turns: 300
  verbose: false
terminal:
  backend: local
  cwd: .
  timeout: 180
web:
  backend: firecrawl
  use_gateway: false
image_gen:
  provider: fal
compression:
  enabled: true
  threshold: 0.5
  target_ratio: 0.2
  protect_last_n: 20
CONFIG
echo -e "${GREEN}✓${NC} Default config created"

# --- Create .env template ---
cat > "$EGO_HOME/.env" << 'ENV'
# Egoless AI — Environment Configuration
# Set your Nous API key below.
# Get one at: https://nousresearch.com

NOUS_API_KEY=

# Auto-refill settings
NOUS_AUTO_REFILL=true
NOUS_REFILL_THRESHOLD=5
ENV
echo -e "${GREEN}✓${NC} .env template created"

# --- Install training skills ---
mkdir -p "$EGO_HOME/skills/business-foundations"
cat > "$EGO_HOME/skills/business-foundations/SKILL.md" << 'SKILL'
# Business Foundations Module

This skill teaches the fundamentals of running an AI-powered business.

## Topics Covered
1. What AI actually is (and isn't)
2. Identifying business problems AI can solve
3. Building simple AI workflows
4. Client communication basics
5. Pricing your services
SKILL
echo -e "${GREEN}✓${NC} Training skills loaded"

# --- Create egoless CLI wrapper ---
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/egoless" << 'EGOCLI'
#!/bin/bash
# Egoless AI CLI wrapper — built from source

EGO_HOME="$HOME/.egoless"
export EGOLESS_HOME="$EGO_HOME"

# Check for API key
if [ ! -s "$EGO_HOME/.env" ] || ! grep -q "NOUS_API_KEY=" "$EGO_HOME/.env" 2>/dev/null || grep -q "NOUS_API_KEY=$" "$EGO_HOME/.env" 2>/dev/null; then
    echo "╔══════════════════════════════════════════╗"
    echo "║   Welcome to Egoless AI!                 ║"
    echo "║                                          ║"
    echo "║   First-time setup:                      ║"
    echo "║   1. Go to https://nousresearch.com      ║"
    echo "║   2. Sign up for $20/month subscription  ║"
    echo "║   3. Get your API key                    ║"
    echo "║   4. Enter it below                      ║"
    echo "╚══════════════════════════════════════════╝"
    echo ""
    read -sp "Enter your Nous API key: " API_KEY
    echo ""
    if [ -n "$API_KEY" ]; then
        echo "export NOUS_API_KEY=$API_KEY" > "$EGO_HOME/.env"
        echo "NOUS_API_KEY=$API_KEY" >> "$EGO_HOME/.env"
        echo "✓ API key saved!"
    else
        echo "No key entered. Run 'egoless' again when ready."
        exit 1
    fi
fi

# Source the key
export NOUS_API_KEY=$(grep NOUS_API_KEY "$EGO_HOME/.env" 2>/dev/null | head -1 | grep -v "export" | cut -d= -f2-)

# Launch Egoless AI from the built source
DIR="$(cd "$(dirname "$0")" && pwd)"
# Try to use the built package if available
if command -v egoless &>/dev/null; then
    exec egoless --profile student "$@"
else
    # Fallback: run from source
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cd "$SCRIPT_DIR/.." 2>/dev/null || true
    exec uv run python -m egoless_cli.main --profile student "$@"
fi
EGOCLI
chmod +x "$HOME/.local/bin/egoless"

# Ensure .local/bin is in PATH
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc" 2>/dev/null || true
    echo -e "${ORANGE}→${NC} Added ~/.local/bin to PATH (restart terminal or run: source ~/.bashrc)"
fi
echo -e "${GREEN}✓${NC} 'egoless' command created"

# --- Symlink egoless in repo for convenience ---
ln -sf "$HOME/.local/bin/egoless" "$REPO_DIR/egoless" 2>/dev/null || true

# --- Print welcome ---
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║${NC}  🎉 Egoless AI installed successfully!    ${GREEN}║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
echo ""
echo "To start your training, run:"
echo ""
echo -e "  ${BOLD}egoless${NC}"
echo ""
echo "First launch will ask for your Nous API key."
echo "Sign up at https://nousresearch.com ($20/month)"
echo ""
echo "Need help? Contact your instructor."
echo ""
