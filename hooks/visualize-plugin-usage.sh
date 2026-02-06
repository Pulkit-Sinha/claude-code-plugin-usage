#!/bin/bash

STATS_FILE="$HOME/.claude/plugin-usage.json"
HISTORY_FILE="$HOME/.claude/plugin-usage-history.jsonl"

# Default settings
MODE="plugins"
MAX_BAR_WIDTH=50
DAYS=30
FROM_DATE=""
TO_DATE=""

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --trend)
      MODE="trend"
      shift
      ;;
    --tools)
      MODE="tools"
      shift
      ;;
    --monthly)
      MODE="monthly"
      shift
      ;;
    --from)
      FROM_DATE="$2"
      shift 2
      ;;
    --to)
      TO_DATE="$2"
      shift 2
      ;;
    --days)
      DAYS="$2"
      shift 2
      ;;
    --help)
      echo "Usage: $0 [OPTIONS]"
      echo ""
      echo "Generate ASCII bar charts for Claude Code plugin usage"
      echo ""
      echo "Options:"
      echo "  (no args)       Show plugin comparison chart (default)"
      echo "  --trend         Show daily usage trend for last 30 days"
      echo "  --tools         Show top 20 tools with usage bars"
      echo "  --monthly       Show month-by-month comparison"
      echo "  --from DATE     Start date for trend (YYYY-MM-DD)"
      echo "  --to DATE       End date for trend (YYYY-MM-DD)"
      echo "  --days N        Number of days for trend (default: 30)"
      echo "  --help          Show this help message"
      echo ""
      echo "Examples:"
      echo "  $0                              # Plugin comparison"
      echo "  $0 --trend                      # Last 30 days trend"
      echo "  $0 --trend --days 7             # Last 7 days trend"
      echo "  $0 --tools                      # Top 20 tools"
      echo "  $0 --monthly                    # Monthly comparison"
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      echo "Run '$0 --help' for usage information"
      exit 1
      ;;
  esac
done

# Function to draw a bar chart
# Args: label, value, max_value
draw_bar() {
  local label="$1"
  local value="$2"
  local max_value="$3"
  local bar_width=0

  if [ "$max_value" -gt 0 ]; then
    bar_width=$(awk "BEGIN {printf \"%.0f\", ($value * $MAX_BAR_WIDTH) / $max_value}")
  fi

  # Generate bar using Unicode block character
  local bar=""
  if [ "$bar_width" -gt 0 ]; then
    bar=$(printf '█%.0s' $(seq 1 $bar_width))
  fi

  # Print with alignment
  printf "%-20s %s %d\n" "$label" "$bar" "$value"
}

# Plugin comparison chart (default)
show_plugin_chart() {
  if [ ! -f "$STATS_FILE" ]; then
    echo "No usage stats found yet. Use Claude Code to generate stats!"
    exit 0
  fi

  echo "📊 Plugin Usage Comparison"
  echo ""

  # Get plugin data and find max value
  local plugin_data=$(jq -r '.plugins | to_entries | sort_by(-.value) | .[] | "\(.key):\(.value)"' "$STATS_FILE")

  if [ -z "$plugin_data" ]; then
    echo "No plugin data available"
    exit 0
  fi

  local max_value=$(echo "$plugin_data" | cut -d':' -f2 | sort -rn | head -1)

  echo "$plugin_data" | while IFS=':' read -r name value; do
    draw_bar "$name" "$value" "$max_value"
  done

  # Also show skills if any exist
  local skill_count=$(jq '.skills | length' "$STATS_FILE")
  if [ "$skill_count" -gt 0 ]; then
    echo ""
    echo "✨ Skills Usage"
    echo ""

    local skill_data=$(jq -r '.skills | to_entries | sort_by(-.value) | .[] | "\(.key):\(.value)"' "$STATS_FILE")
    local skill_max=$(echo "$skill_data" | cut -d':' -f2 | sort -rn | head -1)

    echo "$skill_data" | while IFS=':' read -r name value; do
      draw_bar "$name" "$value" "$skill_max"
    done
  fi
}

# Daily trend chart
show_trend_chart() {
  if [ ! -f "$HISTORY_FILE" ] || [ ! -s "$HISTORY_FILE" ]; then
    echo "No usage history found yet. Use Claude Code to generate data!"
    exit 0
  fi

  # Calculate date range
  if [ -z "$FROM_DATE" ]; then
    # Default: last N days
    FROM_DATE=$(date -u -v-${DAYS}d +"%Y-%m-%d" 2>/dev/null || date -u -d "$DAYS days ago" +"%Y-%m-%d" 2>/dev/null)
  fi

  if [ -z "$TO_DATE" ]; then
    TO_DATE=$(date -u +"%Y-%m-%d")
  fi

  echo "📈 Daily Usage Trend ($FROM_DATE to $TO_DATE)"
  echo ""

  # Extract daily counts
  local daily_data=$(grep "^{" "$HISTORY_FILE" | jq -r --arg from "$FROM_DATE" --arg to "${TO_DATE}T23:59:59Z" '
    select(.timestamp >= $from and .timestamp <= $to) | .timestamp[0:10]
  ' | sort | uniq -c | awk '{print $2":"$1}')

  if [ -z "$daily_data" ]; then
    echo "No data available for the specified date range"
    exit 0
  fi

  local max_value=$(echo "$daily_data" | cut -d':' -f2 | sort -rn | head -1)

  echo "$daily_data" | while IFS=':' read -r date count; do
    draw_bar "$date" "$count" "$max_value"
  done
}

# Top tools chart
show_tools_chart() {
  if [ ! -f "$STATS_FILE" ]; then
    echo "No usage stats found yet. Use Claude Code to generate stats!"
    exit 0
  fi

  echo "🔧 Top 20 Most Used Tools"
  echo ""

  local tool_data=$(jq -r '.tools | to_entries | sort_by(-.value) | .[0:20] | .[] | "\(.key):\(.value)"' "$STATS_FILE")

  if [ -z "$tool_data" ]; then
    echo "No tool data available"
    exit 0
  fi

  local max_value=$(echo "$tool_data" | cut -d':' -f2 | sort -rn | head -1)
  local total=$(jq '[.tools[]] | add' "$STATS_FILE")

  echo "$tool_data" | while IFS=':' read -r name value; do
    # Calculate percentage
    local percentage=$(awk "BEGIN {printf \"%.1f%%\", ($value * 100.0) / $total}")
    draw_bar "$name" "$value" "$max_value"
  done

  echo ""
  echo "Total: $total tool calls"
}

# Monthly comparison chart
show_monthly_chart() {
  if [ ! -f "$HISTORY_FILE" ] || [ ! -s "$HISTORY_FILE" ]; then
    echo "No usage history found yet. Use Claude Code to generate data!"
    exit 0
  fi

  echo "📅 Monthly Usage Comparison"
  echo ""

  # Extract unique months and counts
  local monthly_data=$(grep "^{" "$HISTORY_FILE" | jq -r '.timestamp[0:7]' | sort | uniq -c | awk '{print $2":"$1}')

  if [ -z "$monthly_data" ]; then
    echo "No monthly data available"
    exit 0
  fi

  local max_value=$(echo "$monthly_data" | cut -d':' -f2 | sort -rn | head -1)

  echo "$monthly_data" | while IFS=':' read -r month count; do
    draw_bar "$month" "$count" "$max_value"
  done
}

# Execute based on mode
case $MODE in
  plugins)
    show_plugin_chart
    ;;
  trend)
    show_trend_chart
    ;;
  tools)
    show_tools_chart
    ;;
  monthly)
    show_monthly_chart
    ;;
esac

exit 0
