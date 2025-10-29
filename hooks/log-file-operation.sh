#!/bin/bash
# Log file operations to session-log.xml
# Usage: log-file-operation.sh <operation_type> <file_path>

OPERATION_TYPE="$1"
FILE_PATH="$2"

# Find session-log.xml in current directory or parent directories
SESSION_LOG=""
CURRENT_DIR=$(pwd)

while [ "$CURRENT_DIR" != "/" ]; do
  if [ -f "$CURRENT_DIR/session-log.xml" ]; then
    SESSION_LOG="$CURRENT_DIR/session-log.xml"
    break
  fi
  CURRENT_DIR=$(dirname "$CURRENT_DIR")
done

if [ -z "$SESSION_LOG" ]; then
  # No session log found, silently exit (not in a worktree)
  exit 0
fi

# Check if session-log.xml has file-operations section
if ! grep -q "<file-operations>" "$SESSION_LOG" 2>/dev/null; then
  # No file-operations section, can't log
  exit 0
fi

# Get timestamp
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Extract agent type from CLAUDE_AGENT_TYPE environment variable if available
AGENT_TYPE="${CLAUDE_AGENT_TYPE:-unknown}"

# Extract task ID from CLAUDE_TASK_ID environment variable if available
TASK_ID="${CLAUDE_TASK_ID:-unknown}"

# Create temp file
TEMP_FILE="${SESSION_LOG}.tmp"

# Process file line by line, inserting before </file-operations>
while IFS= read -r line || [ -n "$line" ]; do
  if [[ "$line" =~ \</file-operations\> ]]; then
    # Insert file operation before closing tag
    echo "    <file-operation type=\"$OPERATION_TYPE\" timestamp=\"$TIMESTAMP\">"
    echo "      <path>$FILE_PATH</path>"
    echo "      <agent>$AGENT_TYPE</agent>"
    echo "      <task-id>$TASK_ID</task-id>"
    echo "    </file-operation>"
  fi
  echo "$line"
done < "$SESSION_LOG" > "$TEMP_FILE"

# Replace original file
mv "$TEMP_FILE" "$SESSION_LOG"

exit 0
