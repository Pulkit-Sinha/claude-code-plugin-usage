#!/bin/bash
set -e

echo "🚀 Installing Claude Code Plugin Usage Tracker..."
echo ""

# Check if .claude directory exists
if [ ! -d "$HOME/.claude" ]; then
  echo "❌ Error: ~/.claude directory not found. Is Claude Code installed?"
  exit 1
fi

# Create hooks directory if it doesn't exist
mkdir -p "$HOME/.claude/hooks"

# Copy hook scripts
echo "📋 Copying hook scripts..."
cp hooks/track-plugin-usage.sh "$HOME/.claude/hooks/"
cp hooks/view-plugin-stats.sh "$HOME/.claude/hooks/"
cp hooks/monthly-plugin-summary.sh "$HOME/.claude/hooks/"
cp hooks/visualize-plugin-usage.sh "$HOME/.claude/hooks/"
cp hooks/check-unused-plugins.sh "$HOME/.claude/hooks/"

# Make scripts executable
chmod +x "$HOME/.claude/hooks/track-plugin-usage.sh"
chmod +x "$HOME/.claude/hooks/view-plugin-stats.sh"
chmod +x "$HOME/.claude/hooks/monthly-plugin-summary.sh"
chmod +x "$HOME/.claude/hooks/visualize-plugin-usage.sh"
chmod +x "$HOME/.claude/hooks/check-unused-plugins.sh"

echo "✅ Hook scripts installed"

# Check if settings.json exists
if [ ! -f "$HOME/.claude/settings.json" ]; then
  echo "📝 Creating settings.json..."
  cat > "$HOME/.claude/settings.json" << 'EOF'
{
  "hooks": {
    "PostToolUse": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "$HOME/.claude/hooks/track-plugin-usage.sh",
            "async": true
          }
        ]
      }
    ]
  }
}
EOF
  echo "✅ Settings file created"
else
  echo "⚠️  Settings file already exists"
  echo ""
  echo "Please manually add this to your ~/.claude/settings.json:"
  echo ""
  cat << 'EOF'
  "hooks": {
    "PostToolUse": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "$HOME/.claude/hooks/track-plugin-usage.sh",
            "async": true
          }
        ]
      }
    ]
  }
EOF
  echo ""
fi

# Initialize data files
if [ ! -f "$HOME/.claude/plugin-usage.json" ]; then
  echo '{"tools": {}, "plugins": {}, "skills": {}}' > "$HOME/.claude/plugin-usage.json"
  echo "✅ Initialized plugin-usage.json"
fi

if [ ! -f "$HOME/.claude/plugin-usage-history.jsonl" ]; then
  touch "$HOME/.claude/plugin-usage-history.jsonl"
  echo "✅ Initialized plugin-usage-history.jsonl"
fi

if [ ! -f "$HOME/.claude/plugin-alert-history.json" ]; then
  echo '{}' > "$HOME/.claude/plugin-alert-history.json"
  echo "✅ Initialized plugin-alert-history.json"
fi

echo ""
echo "✨ Installation complete!"
echo ""
echo "📊 Usage:"
echo "  View stats:         ~/.claude/hooks/view-plugin-stats.sh"
echo "  Visualize usage:    ~/.claude/hooks/visualize-plugin-usage.sh"
echo "  Monthly summary:    ~/.claude/hooks/monthly-plugin-summary.sh"
echo "  Specific month:     ~/.claude/hooks/monthly-plugin-summary.sh 2026-02"
echo "  Check unused:       ~/.claude/hooks/check-unused-plugins.sh"
echo ""
echo "🎯 Tracking will start automatically on your next Claude Code tool use!"
