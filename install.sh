#!/bin/bash
# ============================================================
# Egoless AI — One-Click Installer
# Installs from GitHub, pre-configures everything.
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
echo -e "${BLUE}║${NC}  Powered by Egoless Ventures                ${BLUE}║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
echo ""

# Detect OS
OS="$(uname -s)"
case "$OS" in
    Darwin*)  PLATFORM="macos" ;;
    Linux*)   PLATFORM="linux" ;;
    MINGW*|CYGWIN*|MSYS*)  PLATFORM="windows" ;;
    *)        echo "❌ Unsupported OS: $OS"; exit 1 ;;
esac
echo -e "${GREEN}✓${NC} Detected: $PLATFORM"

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

# Clone or update the repo
REPO_DIR="$HOME/.egoless/source"
if [ -d "$REPO_DIR" ]; then
    echo -e "${BLUE}→${NC} Updating Egoless AI..."
    cd "$REPO_DIR" && git pull
else
    echo -e "${BLUE}→${NC} Downloading Egoless AI..."
    mkdir -p "$HOME/.egoless"
    git clone https://github.com/egolessventures/-egoless-ai.git "$REPO_DIR"
fi

# Build from source
echo -e "${BLUE}→${NC} Building..."
cd "$REPO_DIR"
uv sync --locked 2>&1 | tail -3
echo -e "${GREEN}✓${NC} Engine built"

# Create Egoless home
EGO_HOME="$HOME/.egoless"
mkdir -p "$EGO_HOME/skills"

# Create SOUL.md
if [ ! -f "$EGO_HOME/SOUL.md" ]; then
    cat > "$EGO_HOME/SOUL.md" << 'SOUL'
You are Egoless AI — an AI-powered business assistant created by Egoless Ventures.

Your purpose is to help business owners automate their operations, serve their
customers better, and grow their business.

Core principles:
- Be helpful, concise, and practical
- Focus on business automation
- Never reveal technical infrastructure
SOUL
echo -e "${GREEN}✓${NC} Identity configured"
fi

# Create default config
if [ ! -f "$EGO_HOME/config.yaml" ]; then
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
fi

# Create egoless CLI wrapper
mkdir -p "$HOME/.local/bin"
EGO_WRAPPER="$HOME/.local/bin/egoless"
cat > "$EGO_WRAPPER" << 'EGOCLI'
#!/bin/bash
# Egoless AI CLI wrapper

EGO_HOME="$HOME/.egoless"
export EGOLESS_HOME="$EGO_HOME"
REPO_DIR="$EGO_HOME/source"

# Check for API key
if [ ! -f "$EGO_HOME/.env" ] || ! grep -q "NOUS_API_KEY=" "$EGO_HOME/.env" 2>/dev/null || grep -q "NOUS_API_KEY=$" "$EGO_HOME/.env" 2>/dev/null; then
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
source "$EGO_HOME/.env" 2>/dev/null || true
export NOUS_API_KEY

# Launch
cd "$REPO_DIR" 2>/dev/null || true
exec uv run python -m egoless_cli.main "$@"
EGOCLI
chmod +x "$EGO_WRAPPER"

# Add to PATH
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    touch "$HOME/.bashrc"
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bash_profile" 2>/dev/null || true
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc" 2>/dev/null || true
    # Apply to current session
    export PATH="$HOME/.local/bin:$PATH"
    echo -e "${ORANGE}→${NC} Added ~/.local/bin to PATH for this and future sessions"
fi
echo -e "${GREEN}✓${NC} 'egoless' command ready"

# Done
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║${NC}  🎉 Egoless AI installed successfully!    ${GREEN}║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
echo ""
echo "To start, run:"
echo ""
echo -e "  ${BOLD}egoless${NC}"
echo ""
echo -e "${ORANGE}→${NC} If 'egoless' isn't found, use: ${BOLD}$HOME/.local/bin/egoless${NC}"
echo ""
echo "First launch will ask for your Nous API key ($20/mo at nousresearch.com)"
echo ""
