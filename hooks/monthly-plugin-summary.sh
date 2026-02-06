#!/bin/bash

HISTORY_FILE="$HOME/.claude/plugin-usage-history.jsonl"

if [ ! -f "$HISTORY_FILE" ]; then
  echo "No usage history found yet. Use Claude Code to generate data!"
  exit 0
fi

# Optional: specify month (e.g., 2026-02) or show all months
TARGET_MONTH="${1:-}"

echo "=== Claude Code Plugin Usage - Monthly Summary ==="
echo ""

if [ -n "$TARGET_MONTH" ]; then
  # Show specific month
  echo "📅 Month: $TARGET_MONTH"
  echo ""

  # Filter by month and generate summary
  grep "^{" "$HISTORY_FILE" | jq -r --arg month "$TARGET_MONTH" '
    select(.timestamp | startswith($month))
  ' > /tmp/month_data.json

  if [ ! -s /tmp/month_data.json ]; then
    echo "No data for $TARGET_MONTH"
    rm /tmp/month_data.json
    exit 0
  fi

  echo "🔌 Enabled Plugins:"
  jq -r 'select(.type == "plugin" or .type == "skill") | .name' /tmp/month_data.json | \
    sort | uniq -c | sort -rn | awk '{print "  " $2 ": " $1 " uses"}'

  echo ""
  echo "📊 Plugin Breakdown:"
  jq -r 'select(.type == "plugin") | .name' /tmp/month_data.json | \
    sort | uniq -c | sort -rn | awk '{print "  " $2 ": " $1 " uses"}'

  echo ""
  echo "✨ Skills Breakdown:"
  jq -r 'select(.type == "skill") | .name' /tmp/month_data.json | \
    sort | uniq -c | sort -rn | awk '{print "  " $2 ": " $1 " uses"}'

  echo ""
  echo "🔧 Top Tools:"
  jq -r '.tool' /tmp/month_data.json | \
    sort | uniq -c | sort -rn | head -10 | awk '{print "  " $2 ": " $1 " uses"}'

  echo ""
  echo "📈 Total tool calls: $(cat /tmp/month_data.json | wc -l | tr -d ' ')"

  rm /tmp/month_data.json
else
  # Show all months summary
  echo "📊 All-Time Summary by Month"
  echo ""

  # Extract unique months
  MONTHS=$(grep "^{" "$HISTORY_FILE" | jq -r '.timestamp[0:7]' | sort -u)

  for MONTH in $MONTHS; do
    TOTAL=$(grep "^{" "$HISTORY_FILE" | jq -r --arg month "$MONTH" 'select(.timestamp | startswith($month))' | wc -l | tr -d ' ')

    echo "📅 $MONTH: $TOTAL tool calls"

    # Show plugin breakdown for this month
    echo "   Plugins:"
    grep "^{" "$HISTORY_FILE" | jq -r --arg month "$MONTH" '
      select(.timestamp | startswith($month)) |
      select(.type == "plugin" or .type == "skill") |
      .name
    ' | sort | uniq -c | sort -rn | awk '{print "     " $2 ": " $1}'

    echo ""
  done

  echo "---"
  echo "💡 Tip: Run '$0 YYYY-MM' to see detailed breakdown for a specific month"
  echo "   Example: $0 2026-02"
fi
