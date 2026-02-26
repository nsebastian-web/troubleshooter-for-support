#!/usr/bin/env bash
# Troubleshooter for Support — Uninstall Script
# Removes skills, agents, and MCP servers installed by this plugin.
# Optionally removes internal data (session logs, reports, repo cache).

set -e

PLUGIN_NAME="troubleshooter-for-support"
CLAUDE_DIR="$HOME/.claude"
SKILLS_DEST="$CLAUDE_DIR/skills/$PLUGIN_NAME"
AGENTS_DEST="$CLAUDE_DIR/agents"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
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

ok()   { echo -e "  ${GREEN}✓${NC} $1"; }
warn() { echo -e "  ${YELLOW}⚠${NC}  $1"; }
info() { echo -e "  $1"; }

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Uninstalling Troubleshooter for Support"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ─────────────────────────────────────────────
# Confirm
# ─────────────────────────────────────────────
echo "  This will remove:"
echo "    - Skills from: $SKILLS_DEST"
echo "    - Agents from: $AGENTS_DEST/ts-*.md"
echo "    - GitHub MCP and Playwright MCP server entries"
echo ""
read -p "  Proceed with uninstall? (yes / no): " CONFIRM
if [[ "$CONFIRM" != "yes" ]]; then
  echo "  Uninstall cancelled."
  exit 0
fi

# ─────────────────────────────────────────────
# Handle internal data
# ─────────────────────────────────────────────
echo ""
echo "  Your session history and reports are stored in:"
echo "    $SKILLS_DEST/_internal/"
echo ""
read -p "  Delete session history and reports? (yes to delete / no to keep): " DELETE_DATA

# ─────────────────────────────────────────────
# Remove sub-agents
# ─────────────────────────────────────────────
info "Removing sub-agents..."
REMOVED=0
for agent in "$AGENTS_DEST"/ts-*.md; do
  if [ -f "$agent" ]; then
    rm "$agent"
    ok "Removed: $(basename "$agent")"
    REMOVED=$((REMOVED + 1))
  fi
done
if [ "$REMOVED" -eq 0 ]; then
  warn "No ts-* agents found in $AGENTS_DEST"
else
  ok "$REMOVED agents removed"
fi

# ─────────────────────────────────────────────
# Remove top-level slash command entries
# ─────────────────────────────────────────────
info "Removing top-level slash commands..."
for cmd in troubleshoot troubleshoot-setup; do
  if [ -d "$CLAUDE_DIR/skills/$cmd" ]; then
    rm -rf "$CLAUDE_DIR/skills/$cmd"
    ok "Removed: /$cmd"
  else
    warn "/$cmd not found — may already be removed"
  fi
done

# ─────────────────────────────────────────────
# Remove skills (optionally preserve _internal)
# ─────────────────────────────────────────────
if [ -d "$SKILLS_DEST" ]; then
  info "Removing skill files..."

  if [[ "$DELETE_DATA" == "yes" ]]; then
    rm -rf "$SKILLS_DEST"
    ok "Skill directory fully removed (including session data)"
  else
    # Remove everything except _internal
    find "$SKILLS_DEST" -mindepth 1 -maxdepth 1 ! -name '_internal' -exec rm -rf {} +
    ok "Skill files removed (session data preserved at $SKILLS_DEST/_internal/)"
  fi
else
  warn "Skill directory not found at $SKILLS_DEST — may already be removed"
fi

# ─────────────────────────────────────────────
# Remove MCP servers
# ─────────────────────────────────────────────
info "Removing MCP server entries..."

if command -v claude &> /dev/null; then
  # Try to remove github and playwright MCP entries
  claude mcp remove github 2>/dev/null && ok "GitHub MCP removed" || warn "GitHub MCP not found (may not have been installed)"
  claude mcp remove playwright 2>/dev/null && ok "Playwright MCP removed" || warn "Playwright MCP not found (may not have been installed)"
else
  warn "claude CLI not found — MCP entries may need manual removal"
  warn "To remove manually: claude mcp remove github && claude mcp remove playwright"
fi

# ─────────────────────────────────────────────
# Remove stored token (method depends on OS)
# ─────────────────────────────────────────────
info "Removing stored GitHub token..."
case "$DETECTED_OS" in
  macos)
    security delete-generic-password -a "troubleshooter-for-support" -s "github-pat" 2>/dev/null \
      && ok "Keychain entry removed" \
      || warn "Keychain entry not found (may have already been removed)"
    ;;
  windows)
    PROFILE_FILE="$HOME/.bash_profile"
    if [ -f "$PROFILE_FILE" ]; then
      sed -i '/# Troubleshooter for Support — GitHub Token/d' "$PROFILE_FILE"
      sed -i '/TROUBLESHOOTER_GITHUB_TOKEN/d' "$PROFILE_FILE"
      ok "Token removed from ~/.bash_profile"
    else
      warn "~/.bash_profile not found — token may need manual removal"
    fi
    ;;
  linux)
    warn "Remove TROUBLESHOOTER_GITHUB_TOKEN from ~/.bashrc or ~/.zshrc manually"
    ;;
esac

# ─────────────────────────────────────────────
# Done
# ─────────────────────────────────────────────
echo ""
echo -e "  ${GREEN}Uninstall complete.${NC}"

if [[ "$DELETE_DATA" != "yes" ]]; then
  echo ""
  echo "  Your reports and session history are preserved at:"
  echo "    $SKILLS_DEST/_internal/"
  echo "  Delete this folder manually when you no longer need it."
fi
echo ""
