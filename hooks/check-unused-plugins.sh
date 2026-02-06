#!/bin/bash

SETTINGS_FILE="$HOME/.claude/settings.json"
HISTORY_FILE="$HOME/.claude/plugin-usage-history.jsonl"
ALERT_HISTORY_FILE="$HOME/.claude/plugin-alert-history.json"

# Default settings
THRESHOLD_DAYS=30
DRY_RUN=false
FORCE=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --force)
      FORCE=true
      shift
      ;;
    --days)
      THRESHOLD_DAYS="$2"
      shift 2
      ;;
    --help)
      echo "Usage: $0 [OPTIONS]"
      echo ""
      echo "Check for unused enabled plugins and send macOS notifications"
      echo ""
      echo "Options:"
      echo "  --dry-run       Show what would be alerted without sending notifications"
      echo "  --days N        Custom threshold in days (default: 30)"
      echo "  --force         Bypass throttling and send alerts immediately"
      echo "  --help          Show this help message"
      echo ""
      echo "Examples:"
      echo "  $0                          # Check with default 30-day threshold"
      echo "  $0 --dry-run                # Preview alerts without sending"
      echo "  $0 --days 7                 # Use 7-day threshold"
      echo "  $0 --force                  # Force alerts even if recently sent"
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      echo "Run '$0 --help' for usage information"
      exit 1
      ;;
  esac
done

# Initialize alert history file if it doesn't exist
if [ ! -f "$ALERT_HISTORY_FILE" ]; then
  echo '{}' > "$ALERT_HISTORY_FILE"
fi

# Function to get enabled plugins
get_enabled_plugins() {
  if [ ! -f "$SETTINGS_FILE" ]; then
    echo ""
    return
  fi

  jq -r '.enabledPlugins | keys[] // empty' "$SETTINGS_FILE" 2>/dev/null | sed 's/@.*//'
}

# Function to get last usage date for a plugin
get_last_usage() {
  local plugin_name="$1"

  if [ ! -f "$HISTORY_FILE" ] || [ ! -s "$HISTORY_FILE" ]; then
    echo ""
    return
  fi

  # Check both plugin and skill types
  grep "^{" "$HISTORY_FILE" | jq -r --arg name "$plugin_name" '
    select(.name == $name) | .timestamp
  ' | tail -1
}

# Function to calculate days since last usage
calculate_days_ago() {
  local last_date="$1"

  if [ -z "$last_date" ]; then
    echo "-1"  # Never used
    return
  fi

  local current_timestamp=$(date +%s)
  local last_timestamp=$(date -jf "%Y-%m-%dT%H:%M:%SZ" "$last_date" +%s 2>/dev/null || \
                         date -d "$last_date" +%s 2>/dev/null)

  if [ -z "$last_timestamp" ]; then
    echo "-1"
    return
  fi

  local days_ago=$(( (current_timestamp - last_timestamp) / 86400 ))
  echo "$days_ago"
}

# Function to check if alert should be throttled
should_throttle() {
  local plugin_name="$1"

  if [ "$FORCE" = true ]; then
    return 1  # Don't throttle
  fi

  local last_alert=$(jq -r --arg name "$plugin_name" '.[$name].last_alert // empty' "$ALERT_HISTORY_FILE" 2>/dev/null)

  if [ -z "$last_alert" ]; then
    return 1  # Never alerted, don't throttle
  fi

  local current_timestamp=$(date +%s)
  local last_alert_timestamp=$(date -jf "%Y-%m-%dT%H:%M:%SZ" "$last_alert" +%s 2>/dev/null || \
                               date -d "$last_alert" +%s 2>/dev/null)

  if [ -z "$last_alert_timestamp" ]; then
    return 1  # Can't parse, don't throttle
  fi

  local days_since_alert=$(( (current_timestamp - last_alert_timestamp) / 86400 ))

  if [ "$days_since_alert" -lt 7 ]; then
    return 0  # Throttle (alerted within last 7 days)
  fi

  return 1  # Don't throttle
}

# Function to send notification
send_notification() {
  local plugin_name="$1"
  local message="$2"

  # Escape special characters for AppleScript
  local escaped_message=$(echo "$message" | sed 's/"/\\"/g')

  osascript -e "display notification \"$escaped_message\" with title \"Claude Plugin Alert\"" 2>/dev/null

  if [ $? -ne 0 ]; then
    echo "⚠️  Warning: Failed to send notification for $plugin_name"
    return 1
  fi

  return 0
}

# Function to update alert history
update_alert_history() {
  local plugin_name="$1"
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  # Read current history
  local current_count=$(jq -r --arg name "$plugin_name" '.[$name].alert_count // 0' "$ALERT_HISTORY_FILE" 2>/dev/null)
  local new_count=$((current_count + 1))

  # Update history
  jq --arg name "$plugin_name" \
     --arg timestamp "$timestamp" \
     --arg count "$new_count" \
     '.[$name] = {last_alert: $timestamp, alert_count: ($count | tonumber)}' \
     "$ALERT_HISTORY_FILE" > "$ALERT_HISTORY_FILE.tmp" && mv "$ALERT_HISTORY_FILE.tmp" "$ALERT_HISTORY_FILE"
}

# Main logic
echo "🔍 Checking for unused plugins (threshold: $THRESHOLD_DAYS days)..."
echo ""

ENABLED_PLUGINS=$(get_enabled_plugins)

if [ -z "$ENABLED_PLUGINS" ]; then
  echo "No enabled plugins found in settings.json"
  exit 0
fi

ALERT_COUNT=0
THROTTLED_COUNT=0

while IFS= read -r plugin_name; do
  # Skip empty lines
  [ -z "$plugin_name" ] && continue

  last_usage=$(get_last_usage "$plugin_name")
  days_ago=$(calculate_days_ago "$last_usage")

  if [ "$days_ago" -eq -1 ]; then
    # Never used
    message="$plugin_name has never been used - consider disabling?"

    if should_throttle "$plugin_name"; then
      echo "⏭️  Skipping $plugin_name (recently alerted)"
      THROTTLED_COUNT=$((THROTTLED_COUNT + 1))
      continue
    fi

    if [ "$DRY_RUN" = true ]; then
      echo "🔔 Would alert: $message"
      ALERT_COUNT=$((ALERT_COUNT + 1))
    else
      if send_notification "$plugin_name" "$message"; then
        echo "🔔 Alerted: $message"
        update_alert_history "$plugin_name"
        ALERT_COUNT=$((ALERT_COUNT + 1))
      fi
    fi
  elif [ "$days_ago" -ge "$THRESHOLD_DAYS" ]; then
    # Unused for N+ days
    message="$plugin_name unused for $days_ago days - consider disabling?"

    if should_throttle "$plugin_name"; then
      echo "⏭️  Skipping $plugin_name (recently alerted)"
      THROTTLED_COUNT=$((THROTTLED_COUNT + 1))
      continue
    fi

    if [ "$DRY_RUN" = true ]; then
      echo "🔔 Would alert: $message"
      ALERT_COUNT=$((ALERT_COUNT + 1))
    else
      if send_notification "$plugin_name" "$message"; then
        echo "🔔 Alerted: $message"
        update_alert_history "$plugin_name"
        ALERT_COUNT=$((ALERT_COUNT + 1))
      fi
    fi
  else
    # Still in use
    echo "✓ $plugin_name: used $days_ago days ago (active)"
  fi
done <<< "$ENABLED_PLUGINS"

echo ""
if [ "$DRY_RUN" = true ]; then
  echo "📊 Summary: $ALERT_COUNT plugin(s) would be alerted"
else
  echo "📊 Summary: $ALERT_COUNT alert(s) sent"
fi

if [ "$THROTTLED_COUNT" -gt 0 ]; then
  echo "⏭️  $THROTTLED_COUNT plugin(s) skipped (recently alerted, use --force to override)"
fi

exit 0
