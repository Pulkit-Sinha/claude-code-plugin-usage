#!/bin/bash
set -e

# File to store usage statistics
STATS_FILE="$HOME/.claude/plugin-usage.json"
HISTORY_FILE="$HOME/.claude/plugin-usage-history.jsonl"

# Read hook input
INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name')
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // "unknown"')

# Initialize stats file if needed
if [ ! -f "$STATS_FILE" ]; then
  echo '{"tools": {}, "plugins": {}, "skills": {}}' > "$STATS_FILE"
fi

# Check if this is a Skill tool invocation
if [[ $TOOL_NAME == "Skill" ]]; then
  # Extract the skill name from tool_input
  SKILL_NAME=$(echo "$INPUT" | jq -r '.tool_input.skill // empty')

  if [ -n "$SKILL_NAME" ]; then
    # Track the skill usage in summary stats
    jq --arg tool "$TOOL_NAME" \
       --arg skill "$SKILL_NAME" \
       '.tools[$tool] += 1 | .skills[$skill] += 1' \
       "$STATS_FILE" > "$STATS_FILE.tmp" && mv "$STATS_FILE.tmp" "$STATS_FILE"

    # Log detailed event to history (compact JSON, one per line)
    jq -nc \
      --arg timestamp "$TIMESTAMP" \
      --arg session_id "$SESSION_ID" \
      --arg type "skill" \
      --arg name "$SKILL_NAME" \
      --arg tool "$TOOL_NAME" \
      '{timestamp: $timestamp, session_id: $session_id, type: $type, name: $name, tool: $tool}' \
      >> "$HISTORY_FILE"
  fi
else
  # Determine if it's a plugin and which one
  if [[ $TOOL_NAME == mcp__* ]]; then
    # Handle different MCP naming patterns:
    # mcp__plugin_playwright_playwright__tool -> playwright
    # mcp__ide__tool -> ide
    if [[ $TOOL_NAME == mcp__plugin_* ]]; then
      # Extract from mcp__plugin_<name>_<name>__tool pattern
      PLUGIN_NAME=$(echo "$TOOL_NAME" | sed 's/mcp__plugin_\([^_]*\)_.*/\1/')
      TYPE="plugin"
    else
      # Extract from mcp__<name>__tool pattern
      PLUGIN_NAME=$(echo "$TOOL_NAME" | sed 's/mcp__\([^_]*\)__.*/\1/')
      TYPE="plugin"
    fi
  else
    PLUGIN_NAME="builtin"
    TYPE="builtin"
  fi

  # Update summary counts
  jq --arg tool "$TOOL_NAME" \
     --arg plugin "$PLUGIN_NAME" \
     '.tools[$tool] += 1 | .plugins[$plugin] += 1' \
     "$STATS_FILE" > "$STATS_FILE.tmp" && mv "$STATS_FILE.tmp" "$STATS_FILE"

  # Log detailed event to history (compact JSON, one per line)
  jq -nc \
    --arg timestamp "$TIMESTAMP" \
    --arg session_id "$SESSION_ID" \
    --arg type "$TYPE" \
    --arg name "$PLUGIN_NAME" \
    --arg tool "$TOOL_NAME" \
    '{timestamp: $timestamp, session_id: $session_id, type: $type, name: $name, tool: $tool}' \
    >> "$HISTORY_FILE"
fi

exit 0
