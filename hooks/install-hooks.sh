#!/bin/bash
# Install Claude Code hooks for functional pipeline enforcement

HOOK_SCRIPT="$(dirname "$0")/bash-validator.sh"
SETTINGS_FILE="$HOME/.claude/settings.json"
LOCAL_SETTINGS="$HOME/.claude/settings.local.json"

# Make hook executable
chmod +x "$HOOK_SCRIPT"

# Check which settings file to use
if [[ -f "$LOCAL_SETTINGS" ]]; then
  SETTINGS="$LOCAL_SETTINGS"
else
  SETTINGS="$SETTINGS_FILE"
fi

echo "Installing PreToolUse hook for Bash validation..."

# Create hook configuration
HOOK_CONFIG=$(cat <<EOF
{
  "matcher": "Bash",
  "hooks": [{
    "type": "command",
    "command": "$HOOK_SCRIPT"
  }]
}
EOF
)

# Check if settings file exists
if [[ ! -f "$SETTINGS" ]]; then
  # Create new settings file
  cat > "$SETTINGS" <<EOF
{
  "hooks": {
    "PreToolUse": [
      $HOOK_CONFIG
    ]
  }
}
EOF
  echo "✅ Created new settings with Bash validation hook"
else
  # Update existing settings
  # This is simplified - in production would use proper JSON manipulation
  echo "⚠️  Manual update required for existing settings file"
  echo "Add this to $SETTINGS under hooks.PreToolUse:"
  echo "$HOOK_CONFIG"
fi

echo ""
echo "Hook installed at: $HOOK_SCRIPT"
echo "This will enforce:"
echo "  - Compaction before PR merge"
echo "  - Merge before worktree cleanup"
echo "  - Learning extraction before issue close"
echo ""
echo "To test: Try 'gh pr merge' without compaction"