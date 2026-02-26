#!/usr/bin/env bash
# Troubleshooter for Support — Pre-flight Validation Script
# Checks that all components are correctly installed and configured.
# Run this any time something doesn't seem to be working.

set -e

PLUGIN_NAME="troubleshooter-for-support"
CLAUDE_DIR="$HOME/.claude"
SKILLS_DEST="$CLAUDE_DIR/skills/$PLUGIN_NAME"
AGENTS_DEST="$CLAUDE_DIR/agents"
CONFIG="$SKILLS_DEST/config/.troubleshooter.json"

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

PASS=0
WARN=0
FAIL=0

ok()   { echo -e "  ${GREEN}✓${NC} $1"; PASS=$((PASS+1)); }
warn() { echo -e "  ${YELLOW}⚠${NC}  $1"; WARN=$((WARN+1)); }
fail() { echo -e "  ${RED}✗${NC} $1"; FAIL=$((FAIL+1)); }
head() { echo -e "\n  ${BOLD}$1${NC}"; }

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Troubleshooter for Support — Pre-flight Check"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ─────────────────────────────────────────────
# 1. Check Claude Code installation
# ─────────────────────────────────────────────
head "1. Claude Code"
if command -v claude &> /dev/null; then
  CLAUDE_VERSION=$(claude --version 2>/dev/null || echo "unknown")
  ok "Claude Code installed: $CLAUDE_VERSION"
else
  fail "Claude Code not found. Install from: https://claude.ai/download"
fi

# ─────────────────────────────────────────────
# 2. Check plugin installation
# ─────────────────────────────────────────────
head "2. Plugin Files"
if [ -d "$SKILLS_DEST" ]; then
  ok "Plugin directory: $SKILLS_DEST"
else
  fail "Plugin not installed at $SKILLS_DEST — run: ./scripts/install.sh"
fi

for skill in "SKILL.md" "skills/troubleshoot/SKILL.md" "skills/troubleshoot-setup/SKILL.md"; do
  if [ -f "$SKILLS_DEST/$skill" ]; then
    ok "$skill"
  else
    fail "Missing: $skill"
  fi
done

# ─────────────────────────────────────────────
# 3. Check agents
# ─────────────────────────────────────────────
head "3. Sub-Agents"
EXPECTED_AGENTS=(ts-intake-agent ts-repo-reader ts-log-analyzer ts-site-tester ts-code-detective ts-qa-checker ts-issue-reporter)
for agent in "${EXPECTED_AGENTS[@]}"; do
  if [ -f "$AGENTS_DEST/${agent}.md" ]; then
    ok "${agent}.md"
  else
    fail "Missing agent: ${agent}.md (run: ./scripts/install.sh)"
  fi
done

# ─────────────────────────────────────────────
# 4. Check knowledge base
# ─────────────────────────────────────────────
head "4. Knowledge Base"
KB_FILES=(
  "knowledge/wp-troubleshooting-checklist.md"
  "knowledge/wp-error-patterns.md"
  "knowledge/wp-log-formats.md"
  "knowledge/wp-common-fixes.md"
  "knowledge/wp-environments/standard.md"
  "knowledge/wp-environments/wp-engine.md"
  "knowledge/wp-environments/kinsta.md"
  "knowledge/wp-environments/multisite.md"
)
for kb in "${KB_FILES[@]}"; do
  if [ -f "$SKILLS_DEST/$kb" ]; then
    ok "$kb"
  else
    fail "Missing: $kb"
  fi
done

# ─────────────────────────────────────────────
# 5. Check configuration
# ─────────────────────────────────────────────
head "5. Configuration"
if [ -f "$CONFIG" ]; then
  ok "Config file exists: $CONFIG"

  # Check if config has repos
  if command -v python3 &>/dev/null; then
    REPO_COUNT=$(python3 -c "import json; d=json.load(open('$CONFIG')); print(len(d.get('repos', [])))" 2>/dev/null || echo "0")
  else
    REPO_COUNT=$(grep -c '"slug"' "$CONFIG" 2>/dev/null || echo "0")
  fi

  if [ "$REPO_COUNT" -gt 0 ]; then
    ok "$REPO_COUNT repository(ies) registered"
  else
    warn "No repositories configured — run /troubleshoot-setup to add one"
  fi

  # Check token storage method
  TOKEN_STORAGE=$(grep -o '"github_token_storage": *"[^"]*"' "$CONFIG" | cut -d'"' -f4 || echo "")
  if [ "$TOKEN_STORAGE" = "KEYCHAIN" ]; then
    ok "Token storage: macOS Keychain"

    # Validate keychain entry exists (macOS only)
    if [ "$DETECTED_OS" = "macos" ]; then
      if security find-generic-password -a "troubleshooter-for-support" -s "github-pat" &>/dev/null 2>&1; then
        ok "GitHub token found in Keychain"
      else
        fail "GitHub token not found in Keychain — run /troubleshoot-setup to re-enter token"
      fi
    fi
  elif [ "$TOKEN_STORAGE" = "ENV:TROUBLESHOOTER_GITHUB_TOKEN" ]; then
    ok "Token storage: Environment variable"
    if [ -n "$TROUBLESHOOTER_GITHUB_TOKEN" ]; then
      ok "TROUBLESHOOTER_GITHUB_TOKEN is set"
    else
      fail "TROUBLESHOOTER_GITHUB_TOKEN is not set"
      if [ "$DETECTED_OS" = "windows" ]; then
        warn "Add to ~/.bash_profile: export TROUBLESHOOTER_GITHUB_TOKEN=your-token"
        warn "Then restart Git Bash or run: source ~/.bash_profile"
      else
        warn "Add to ~/.bashrc or ~/.zshrc: export TROUBLESHOOTER_GITHUB_TOKEN=your-token-here"
      fi
    fi
  else
    warn "Token storage method unclear: '$TOKEN_STORAGE' — run /troubleshoot-setup"
  fi
else
  fail "Config file not found — run /troubleshoot-setup"
fi

# ─────────────────────────────────────────────
# 6. Check MCP servers
# ─────────────────────────────────────────────
head "6. MCP Servers"
if command -v claude &>/dev/null; then
  MCP_LIST=$(claude mcp list 2>/dev/null || echo "")

  if echo "$MCP_LIST" | grep -qi "github"; then
    ok "GitHub MCP: installed"
  else
    fail "GitHub MCP not found — run: claude mcp add github -- npx -y @modelcontextprotocol/server-github"
  fi

  if echo "$MCP_LIST" | grep -qi "playwright"; then
    ok "Playwright MCP: installed (optional)"
  else
    warn "Playwright MCP not installed (optional — run /troubleshoot-setup to install)"
  fi
else
  warn "Cannot check MCP servers — claude CLI not in PATH"
fi

# ─────────────────────────────────────────────
# 7. Check Node.js (needed for MCP servers)
# ─────────────────────────────────────────────
head "7. Dependencies"
if command -v node &>/dev/null; then
  NODE_VERSION=$(node --version)
  ok "Node.js: $NODE_VERSION"
else
  warn "Node.js not found — required for MCP servers. Install from: https://nodejs.org"
fi

if command -v npx &>/dev/null; then
  ok "npx: available"
else
  warn "npx not found — required for MCP server installation"
fi

# ─────────────────────────────────────────────
# 8. Check internal storage
# ─────────────────────────────────────────────
head "8. Internal Storage"
for dir in "_internal" "_internal/sessions" "_internal/repo-index" "_internal/reports"; do
  if [ -d "$SKILLS_DEST/$dir" ]; then
    ok "$dir/"
  else
    warn "$dir/ missing — will be created on first use"
    mkdir -p "$SKILLS_DEST/$dir"
  fi
done

# Check for stale current-session pointer
CURRENT_SESSION="$SKILLS_DEST/_internal/sessions/.current-session"
if [ -f "$CURRENT_SESSION" ] && [ -s "$CURRENT_SESSION" ]; then
  SESSION_CONTENT=$(cat "$CURRENT_SESSION")
  if [ "$SESSION_CONTENT" != "COMPLETE" ] && [ "$SESSION_CONTENT" != "ARCHIVED" ]; then
    warn "Incomplete session detected: $SESSION_CONTENT"
    warn "Run /troubleshoot to resume or start fresh"
  else
    ok "Session state: clean"
  fi
fi

# ─────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "  Results: ${GREEN}$PASS passed${NC}  ${YELLOW}$WARN warnings${NC}  ${RED}$FAIL failed${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ "$FAIL" -gt 0 ]; then
  echo -e "  ${RED}Action required:${NC} $FAIL check(s) failed."
  echo "  Run /troubleshoot-setup to fix configuration issues."
  echo "  Run ./scripts/install.sh to fix missing files."
  exit 1
elif [ "$WARN" -gt 0 ]; then
  echo -e "  ${YELLOW}$WARN optional item(s) need attention.${NC}"
  echo "  The plugin should work, but consider reviewing the warnings above."
else
  echo -e "  ${GREEN}All checks passed.${NC} You're ready to use /troubleshoot"
fi
echo ""
