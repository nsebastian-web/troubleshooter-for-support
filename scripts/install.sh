#!/usr/bin/env bash
# Troubleshooter for Support — Install Script
# Copies skills and agents to the correct Claude Code locations.
# Run this script from the plugin's root directory, or via setup.sh.

set -e

PLUGIN_NAME="troubleshooter-for-support"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"
CLAUDE_DIR="$HOME/.claude"
SKILLS_DEST="$CLAUDE_DIR/skills/$PLUGIN_NAME"
AGENTS_DEST="$CLAUDE_DIR/agents"

# ─────────────────────────────────────────────
# Colours
# ─────────────────────────────────────────────
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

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
err()  { echo -e "  ${RED}✗${NC} $1"; }
info() { echo -e "  $1"; }

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Installing Troubleshooter for Support"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ─────────────────────────────────────────────
# 1. Create ~/.claude directories if needed
# ─────────────────────────────────────────────
info "Creating Claude Code directories..."
mkdir -p "$CLAUDE_DIR/skills"
mkdir -p "$CLAUDE_DIR/agents"
ok "Directories ready"

# ─────────────────────────────────────────────
# 2. Install skills
# ─────────────────────────────────────────────
info "Installing skills to $SKILLS_DEST..."

if [ -d "$SKILLS_DEST" ]; then
  warn "Existing install found — updating..."
fi

mkdir -p "$SKILLS_DEST"

# Copy plugin components — portable cp (works on Windows Git Bash, macOS, Linux)
# rsync is not used here as it is unavailable on Windows Git Bash by default
for dir in skills knowledge templates; do
  [ -d "$PLUGIN_ROOT/$dir" ] && cp -r "$PLUGIN_ROOT/$dir" "$SKILLS_DEST/"
done
for f in SKILL.md README.md .gitignore; do
  [ -f "$PLUGIN_ROOT/$f" ] && cp "$PLUGIN_ROOT/$f" "$SKILLS_DEST/$f"
done
# Config directory: copy example only; live config handled separately in step 5
mkdir -p "$SKILLS_DEST/config"
[ -f "$PLUGIN_ROOT/config/.troubleshooter.example.json" ] && \
  cp "$PLUGIN_ROOT/config/.troubleshooter.example.json" "$SKILLS_DEST/config/.troubleshooter.example.json"

ok "Skills installed"

# ─────────────────────────────────────────────
# 2b. Install sub-skills as top-level slash commands
#     Claude Code discovers skills at ~/.claude/skills/*/SKILL.md (one level deep).
#     The sub-skills must exist at the top level to be user-invocable as /troubleshoot
#     and /troubleshoot-setup.
# ─────────────────────────────────────────────
info "Installing slash commands (/troubleshoot, /troubleshoot-setup)..."
SUBSKILL_COUNT=0
for skill_dir in "$PLUGIN_ROOT/skills"/*/; do
  if [ -d "$skill_dir" ] && [ -f "$skill_dir/SKILL.md" ]; then
    skill_name="$(basename "$skill_dir")"
    mkdir -p "$CLAUDE_DIR/skills/$skill_name"
    cp "$skill_dir/SKILL.md" "$CLAUDE_DIR/skills/$skill_name/SKILL.md"
    ok "Command: /$skill_name"
    SUBSKILL_COUNT=$((SUBSKILL_COUNT + 1))
  fi
done
ok "$SUBSKILL_COUNT slash commands installed"

# ─────────────────────────────────────────────
# 3. Install sub-agents (with ts- prefix)
# ─────────────────────────────────────────────
info "Installing sub-agents to $AGENTS_DEST/..."

AGENTS_SOURCE="$PLUGIN_ROOT/agents"
AGENT_COUNT=0

for agent_file in "$AGENTS_SOURCE"/ts-*.md; do
  if [ -f "$agent_file" ]; then
    agent_name="$(basename "$agent_file")"
    cp "$agent_file" "$AGENTS_DEST/$agent_name"
    ok "Agent: $agent_name"
    AGENT_COUNT=$((AGENT_COUNT + 1))
  fi
done

if [ "$AGENT_COUNT" -eq 0 ]; then
  err "No agent files found in $AGENTS_SOURCE"
  echo "  Expected files matching: ts-*.md"
  exit 1
fi

ok "$AGENT_COUNT agents installed"

# ─────────────────────────────────────────────
# 4. Create _internal directory structure
# ─────────────────────────────────────────────
info "Setting up internal storage directories..."

INTERNAL="$SKILLS_DEST/_internal"
mkdir -p "$INTERNAL/sessions"
mkdir -p "$INTERNAL/repo-index"
mkdir -p "$INTERNAL/reports"
mkdir -p "$INTERNAL/log-analysis"

# Ensure .current-session file exists (empty = no active session)
if [ ! -f "$INTERNAL/sessions/.current-session" ]; then
  touch "$INTERNAL/sessions/.current-session"
fi

ok "Internal storage ready"

# ─────────────────────────────────────────────
# 5. Copy config example if no config exists yet
# ─────────────────────────────────────────────
CONFIG_DEST="$SKILLS_DEST/config/.troubleshooter.json"
CONFIG_EXAMPLE="$PLUGIN_ROOT/config/.troubleshooter.example.json"

if [ ! -f "$CONFIG_DEST" ]; then
  info "No config found — copying example config..."
  cp "$CONFIG_EXAMPLE" "$CONFIG_DEST"
  ok "Example config copied (run /troubleshoot-setup to configure)"
else
  ok "Existing config preserved"
fi

# ─────────────────────────────────────────────
# 6. Verify installation
# ─────────────────────────────────────────────
echo ""
echo "  Verifying installation..."
ERRORS=0

# Check skill files (nested within plugin)
for skill in "skills/troubleshoot/SKILL.md" "skills/troubleshoot-setup/SKILL.md" "SKILL.md"; do
  if [ -f "$SKILLS_DEST/$skill" ]; then
    ok "  $skill"
  else
    err "  Missing: $skill"
    ERRORS=$((ERRORS + 1))
  fi
done

# Check top-level slash commands (user-invocable)
for cmd in troubleshoot troubleshoot-setup; do
  if [ -f "$CLAUDE_DIR/skills/$cmd/SKILL.md" ]; then
    ok "  /$cmd (top-level command)"
  else
    err "  Missing top-level command: /$cmd"
    ERRORS=$((ERRORS + 1))
  fi
done

# Check agents
for agent in ts-intake-agent ts-repo-reader ts-log-analyzer ts-site-tester ts-code-detective ts-qa-checker ts-issue-reporter; do
  if [ -f "$AGENTS_DEST/${agent}.md" ]; then
    ok "  ${agent}.md"
  else
    err "  Missing agent: ${agent}.md"
    ERRORS=$((ERRORS + 1))
  fi
done

# Check knowledge base
for kb in "knowledge/wp-troubleshooting-checklist.md" "knowledge/wp-error-patterns.md" "knowledge/wp-log-formats.md" "knowledge/wp-common-fixes.md"; do
  if [ -f "$SKILLS_DEST/$kb" ]; then
    ok "  $kb"
  else
    err "  Missing: $kb"
    ERRORS=$((ERRORS + 1))
  fi
done

echo ""
if [ "$ERRORS" -eq 0 ]; then
  echo -e "  ${GREEN}Installation complete!${NC} ($AGENT_COUNT agents, skills, knowledge base)"
  echo ""
  echo "  Next step: Run /troubleshoot-setup in Claude Code to configure"
  echo "  Then use:  /troubleshoot to start troubleshooting"
else
  echo -e "  ${RED}Installation completed with $ERRORS error(s).${NC}"
  echo "  Please check the messages above and re-run this script."
  exit 1
fi
echo ""
