#!/bin/bash

STATS_FILE="$HOME/.claude/plugin-usage.json"
SETTINGS_FILE="$HOME/.claude/settings.json"

if [ ! -f "$STATS_FILE" ]; then
  echo "No usage stats found yet. Use Claude Code to generate stats!"
  exit 0
fi

echo "=== Claude Code Plugin Usage Statistics ==="
echo ""

# Show data collection period
HISTORY_FILE="$HOME/.claude/plugin-usage-history.jsonl"
if [ -f "$HISTORY_FILE" ] && [ -s "$HISTORY_FILE" ]; then
  FIRST_DATE=$(head -1 "$HISTORY_FILE" | jq -r '.timestamp[0:10]')
  LAST_DATE=$(tail -1 "$HISTORY_FILE" | jq -r '.timestamp[0:10]')
  echo "📅 Tracking Period: $FIRST_DATE to $LAST_DATE"
  echo ""
fi

# Show enabled plugins comparison (combines MCP plugins and skills)
echo "🔌 Enabled Plugins Usage:"

# Get enabled plugins from settings
if [ -f "$SETTINGS_FILE" ]; then
  ENABLED_PLUGINS=$(jq -r '.enabledPlugins | keys[]' "$SETTINGS_FILE" 2>/dev/null)

  # For each enabled plugin, check usage
  echo "$ENABLED_PLUGINS" | while read -r FULL_NAME; do
    # Extract the plugin name before the @ symbol
    PLUGIN_NAME=$(echo "$FULL_NAME" | sed 's/@.*//')

    # Check if it's tracked as an MCP plugin
    MCP_COUNT=$(jq -r --arg name "$PLUGIN_NAME" '.plugins[$name] // 0' "$STATS_FILE")

    # Check if it's tracked as a skill
    SKILL_COUNT=$(jq -r --arg name "$PLUGIN_NAME" '.skills[$name] // 0' "$STATS_FILE")

    # Use whichever count is non-zero
    TOTAL=$((MCP_COUNT + SKILL_COUNT))

    if [ $TOTAL -gt 0 ]; then
      echo "  ✓ $PLUGIN_NAME: $TOTAL uses"
    else
      echo "  ○ $PLUGIN_NAME: 0 uses"
    fi
  done
fi

echo ""
echo "📊 All Plugin Categories:"
jq -r '.plugins | to_entries | sort_by(-.value) | .[] | "  \(.key): \(.value) uses"' "$STATS_FILE"

# Show skills breakdown if any exist
SKILL_COUNT=$(jq '.skills | length' "$STATS_FILE")
if [ "$SKILL_COUNT" -gt 0 ]; then
  echo ""
  echo "✨ Skills Breakdown:"
  jq -r '.skills | to_entries | sort_by(-.value) | .[] | "  \(.key): \(.value) uses"' "$STATS_FILE"
fi

echo ""
echo "🔧 Top 10 Most Used Tools:"
jq -r '.tools | to_entries | sort_by(-.value) | .[0:10] | .[] | "  \(.key): \(.value)"' "$STATS_FILE"
echo ""
echo "Total tool calls: $(jq '[.tools[]] | add' "$STATS_FILE")"
echo ""
echo "💡 Tip: Run '~/.claude/hooks/visualize-plugin-usage.sh' for visual charts"
