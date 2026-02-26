#!/usr/bin/env bash
# Troubleshooter for Support — Setup Script
# Runs the full installation and configuration process.
# Usage: ./scripts/setup.sh
#        ./scripts/setup.sh --update   (update files, preserve config)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"
PLUGIN_NAME="troubleshooter-for-support"
CLAUDE_DIR="$HOME/.claude"
SKILLS_DEST="$CLAUDE_DIR/skills/$PLUGIN_NAME"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

detect_os() {
  case "$OSTYPE" in
    darwin*)  echo "macos" ;;
    linux*)   echo "linux" ;;
    msys*|cygwin*|mingw*) echo "windows" ;;
    *)
      if [ "$OS" = "Windows_NT" ]; then echo "windows"
      else echo "linux"; fi
      ;;
  esac
}
DETECTED_OS=$(detect_os)

UPDATE_MODE=false
if [[ "$1" == "--update" ]]; then
  UPDATE_MODE=true
fi

ok()   { echo -e "  ${GREEN}✓${NC} $1"; }
warn() { echo -e "  ${YELLOW}⚠${NC}  $1"; }
err()  { echo -e "  ${RED}✗${NC} $1"; }
info() { echo -e "  $1"; }
step() { echo -e "\n  ${BOLD}$1${NC}"; }

clear

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if $UPDATE_MODE; then
  echo "  Troubleshooter for Support — Update"
else
  echo "  Troubleshooter for Support — Setup Wizard"
fi
echo "  Claude Code Plugin v1.0.0"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if $UPDATE_MODE; then
  echo "  Updating plugin files (your configuration will be preserved)..."
  bash "$SCRIPT_DIR/install.sh"
  echo ""
  echo -e "  ${GREEN}Update complete!${NC}"
  echo "  Run /troubleshoot to continue troubleshooting."
  exit 0
fi

# ─────────────────────────────────────────────
# Check requirements
# ─────────────────────────────────────────────
step "Checking requirements..."

if ! command -v claude &>/dev/null; then
  err "Claude Code is not installed or not in your PATH."
  echo "  Install from: https://claude.ai/download"
  exit 1
fi
ok "Claude Code found"

if ! command -v node &>/dev/null; then
  warn "Node.js not found — required for MCP servers"
  echo "  Install from: https://nodejs.org"
  read -p "  Continue without Node.js? MCP servers won't install. (yes/no): " CONTINUE_NO_NODE
  if [[ "$CONTINUE_NO_NODE" != "yes" ]]; then exit 1; fi
else
  ok "Node.js found: $(node --version)"
fi

# ─────────────────────────────────────────────
# Step 1 — Install plugin files
# ─────────────────────────────────────────────
step "STEP 1/5 — Installing plugin files..."
bash "$SCRIPT_DIR/install.sh"

# ─────────────────────────────────────────────
# Step 2 — GitHub token
# ─────────────────────────────────────────────
step "STEP 2/5 — GitHub Access Token"
echo ""
echo "  This plugin reads your plugin's source code on GitHub for intelligent"
echo "  troubleshooting. You need a Personal Access Token (PAT) with read access."
echo ""
echo "  How to create one:"
echo "    1. Go to: https://github.com/settings/tokens"
echo "    2. Click 'Fine-grained tokens' → 'Generate new token'"
echo "       OR 'Tokens (classic)' → 'Generate new token'"
echo "    3. Fine-grained: grant 'Contents: Read' for your repository"
echo "       Classic: check the 'repo' scope (or 'public_repo' for public repos)"
echo "    4. Set expiry to 90 days. Copy the token."
echo ""

while true; do
  read -sp "  Paste your GitHub token (input hidden): " GITHUB_TOKEN
  echo ""

  # Basic format check
  if [[ "$GITHUB_TOKEN" == ghp_* ]] || [[ "$GITHUB_TOKEN" == github_pat_* ]]; then
    ok "Token format looks valid"
  else
    warn "Token doesn't match expected format (ghp_* or github_pat_*). Proceeding anyway..."
  fi

  # Validate against GitHub API
  echo -n "  Validating token with GitHub API... "
  API_RESPONSE=$(curl -s -H "Authorization: Bearer $GITHUB_TOKEN" https://api.github.com/user 2>/dev/null)
  if echo "$API_RESPONSE" | grep -q '"login"'; then
    GH_LOGIN=$(echo "$API_RESPONSE" | grep '"login"' | head -1 | sed 's/.*"login": "\([^"]*\)".*/\1/')
    echo -e "${GREEN}✓${NC}"
    ok "Authenticated as: $GH_LOGIN"
    break
  else
    echo -e "${RED}✗${NC}"
    err "Token validation failed. Please check the token and try again."
    read -p "  Try again? (yes/no): " RETRY
    if [[ "$RETRY" != "yes" ]]; then exit 1; fi
  fi
done

# Store token securely — method depends on OS
echo -n "  Storing token securely... "
case "$DETECTED_OS" in
  macos)
    security add-generic-password -a "troubleshooter-for-support" -s "github-pat" -w "$GITHUB_TOKEN" -U 2>/dev/null
    TOKEN_STORAGE="KEYCHAIN"
    echo -e "${GREEN}✓ macOS Keychain${NC}"
    ;;
  windows)
    PROFILE_FILE="$HOME/.bash_profile"
    echo "" >> "$PROFILE_FILE"
    echo "# Troubleshooter for Support — GitHub Token" >> "$PROFILE_FILE"
    echo "export TROUBLESHOOTER_GITHUB_TOKEN='$GITHUB_TOKEN'" >> "$PROFILE_FILE"
    TOKEN_STORAGE="ENV:TROUBLESHOOTER_GITHUB_TOKEN"
    echo -e "${GREEN}✓ Written to ~/.bash_profile${NC}"
    warn "Restart Git Bash (or run: source ~/.bash_profile) to activate the token."
    ;;
  linux)
    echo ""
    warn "Linux detected — token will use environment variable"
    echo "  Add this to your ~/.bashrc or ~/.zshrc:"
    echo "    export TROUBLESHOOTER_GITHUB_TOKEN='$GITHUB_TOKEN'"
    read -p "  Press Enter after adding it and running: source ~/.bashrc "
    TOKEN_STORAGE="ENV:TROUBLESHOOTER_GITHUB_TOKEN"
    ;;
esac

# ─────────────────────────────────────────────
# Step 3 — Register repositories
# ─────────────────────────────────────────────
step "STEP 3/5 — Register Plugin Repositories"
echo ""
echo "  Register the GitHub repositories you want to troubleshoot."
echo "  You can add multiple plugins."
echo ""

REPOS_JSON="[]"
ADD_MORE=true

while $ADD_MORE; do
  echo "  ─────────────────────────────────────"
  read -p "  Plugin display name (e.g. 'Duplicator Pro'): " PLUGIN_DISPLAY_NAME
  read -p "  GitHub repo (owner/repo or full URL): " RAW_REPO_INPUT

  # Normalize input
  REPO_PATH=$(echo "$RAW_REPO_INPUT" | sed 's|https://github.com/||' | sed 's|/$||')
  REPO_OWNER=$(echo "$REPO_PATH" | cut -d'/' -f1)
  REPO_NAME=$(echo "$REPO_PATH" | cut -d'/' -f2)

  read -p "  Default branch [main]: " REPO_BRANCH
  REPO_BRANCH="${REPO_BRANCH:-main}"

  read -p "  Brief description (optional): " REPO_DESC

  # Validate repo access
  echo -n "  Checking repository access... "
  REPO_CHECK=$(curl -s -H "Authorization: Bearer $GITHUB_TOKEN" "https://api.github.com/repos/$REPO_OWNER/$REPO_NAME" 2>/dev/null)

  if echo "$REPO_CHECK" | grep -q '"full_name"'; then
    echo -e "${GREEN}✓${NC}"
    ok "Repository found: $REPO_OWNER/$REPO_NAME"
  else
    echo -e "${RED}✗${NC}"
    err "Repository not found or not accessible."
    warn "Check the owner/repo name and that your token has access."
    read -p "  Add anyway? (yes/no): " ADD_ANYWAY
    if [[ "$ADD_ANYWAY" != "yes" ]]; then
      continue
    fi
  fi

  # Create slug
  REPO_SLUG=$(echo "$PLUGIN_DISPLAY_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g')

  # Append to repos JSON (simple approach)
  NEW_REPO=$(cat <<EOF
{
  "name": "$PLUGIN_DISPLAY_NAME",
  "slug": "$REPO_SLUG",
  "owner": "$REPO_OWNER",
  "repo": "$REPO_NAME",
  "branch": "$REPO_BRANCH",
  "description": "$REPO_DESC",
  "indexed": false,
  "last_indexed": null,
  "last_commit_sha": null
}
EOF
)

  if [ "$REPOS_JSON" = "[]" ]; then
    REPOS_JSON="[$NEW_REPO]"
  else
    REPOS_JSON="[${REPOS_JSON:1:-1},$NEW_REPO]"
  fi

  ok "Added: $PLUGIN_DISPLAY_NAME"

  echo ""
  read -p "  Add another repository? (yes/no): " ADD_ANOTHER
  if [[ "$ADD_ANOTHER" != "yes" ]]; then
    ADD_MORE=false
  fi
done

# Write config
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
CONFIG_PATH="$SKILLS_DEST/config/.troubleshooter.json"

cat > "$CONFIG_PATH" <<EOF
{
  "plugin_version": "1.0.0",
  "github_token_storage": "$TOKEN_STORAGE",
  "repos": $REPOS_JSON,
  "settings": {
    "max_log_lines": 300,
    "cache_ttl_hours": 24,
    "cache_refresh_warning_days": 7,
    "playwright_timeout_seconds": 30,
    "report_sync": null
  },
  "installed_at": "$TIMESTAMP",
  "last_setup_run": "$TIMESTAMP"
}
EOF

ok "Configuration saved"

# ─────────────────────────────────────────────
# Step 4 — Install MCP servers
# ─────────────────────────────────────────────
step "STEP 4/5 — Install MCP Servers"
echo ""

# GitHub MCP (required)
echo "  Installing GitHub MCP (required)..."
if command -v npx &>/dev/null; then
  # Set token in environment for MCP
  export GITHUB_PERSONAL_ACCESS_TOKEN="$GITHUB_TOKEN"
  claude mcp add github --env "GITHUB_PERSONAL_ACCESS_TOKEN=$GITHUB_TOKEN" -- npx -y @modelcontextprotocol/server-github 2>/dev/null \
    && ok "GitHub MCP installed" \
    || warn "GitHub MCP install failed — try manually: claude mcp add github -- npx -y @modelcontextprotocol/server-github"
else
  warn "npx not available — skipping GitHub MCP auto-install"
  warn "Install manually: claude mcp add github -- npx -y @modelcontextprotocol/server-github"
fi

# Playwright MCP (optional)
echo ""
read -p "  Install Playwright MCP for browser-based site testing? (recommended) [yes/no]: " INSTALL_PLAYWRIGHT
if [[ "$INSTALL_PLAYWRIGHT" == "yes" ]]; then
  claude mcp add playwright -- npx -y @executeautomation/playwright-mcp-server 2>/dev/null \
    && ok "Playwright MCP installed" \
    || warn "Playwright MCP install failed — try manually: claude mcp add playwright -- npx -y @executeautomation/playwright-mcp-server"
else
  info "Playwright MCP skipped (you can install later via /troubleshoot-setup)"
fi

# ─────────────────────────────────────────────
# Step 5 — Initial repo indexing notice
# ─────────────────────────────────────────────
step "STEP 5/5 — Repository Indexing"
echo ""
echo "  The first time you run /troubleshoot, the plugin will index your"
echo "  registered repositories (build the file map and detect log formats)."
echo "  This happens automatically during your first session."
echo ""
ok "Indexing will run automatically on first /troubleshoot session"

# ─────────────────────────────────────────────
# Run validation
# ─────────────────────────────────────────────
echo ""
info "Running pre-flight checks..."
bash "$SCRIPT_DIR/validate-config.sh" || true

# ─────────────────────────────────────────────
# Done
# ─────────────────────────────────────────────
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "  ${GREEN}✅ Setup Complete!${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  IMPORTANT: Token Renewal Reminder"
echo "  Your GitHub token expires in ~90 days."
echo "  Set a calendar reminder to run /troubleshoot-setup in 80 days."
echo ""
echo "  You're ready to start troubleshooting!"
echo "  In any Claude Code session, type:"
echo ""
echo -e "    ${BOLD}/troubleshoot${NC}"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
