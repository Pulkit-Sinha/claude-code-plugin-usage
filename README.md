# Claude Code Plugin Usage Tracker

Track and analyze your Claude Code plugin usage with detailed monthly reports.

## 📊 Features

- **Automatic Tracking**: Logs every tool and plugin use with timestamps
- **ASCII Visualizations**: Beautiful terminal-based bar charts for usage analysis
- **Unused Plugin Alerts**: macOS notifications for plugins unused 30+ days
- **Monthly Reports**: Generate detailed usage summaries by month
- **Plugin Comparison**: Compare usage across your enabled plugins
- **Zero Configuration**: Works with any plugin you install
- **Async Execution**: Non-blocking tracking that won't slow down Claude

## 🎯 What Gets Tracked

- **MCP Plugins**: Playwright, IDE tools, and any MCP servers you install
- **Skills**: frontend-design, commit-message-teacher, and custom skills
- **Builtin Tools**: Read, Edit, Bash, Grep, Glob, Write, etc.
- **Timestamps**: Every usage logged with date/time for monthly analysis

## 📦 Installation

1. Clone this repository:
```bash
git clone https://github.com/YOUR-USERNAME/claude-plugin-tracker.git
cd claude-plugin-tracker
```

2. Run the installation script:
```bash
./install.sh
```

This will:
- Copy hook scripts to `~/.claude/hooks/`
- Update your `~/.claude/settings.json` with the PostToolUse hook
- Make all scripts executable
- Create initial data files

## 🔧 Usage

### View Current Statistics (Text)
```bash
~/.claude/hooks/view-plugin-stats.sh
```

**Example output:**
```
=== Claude Code Plugin Usage Statistics ===

📅 Tracking Period: 2026-02-01 to 2026-02-06

🔌 Enabled Plugins Usage:
  ✓ frontend-design: 15 uses
  ✓ playwright: 8 uses

📊 All Plugin Categories:
  builtin: 342 uses
  playwright: 8 uses
  ide: 5 uses

✨ Skills Breakdown:
  frontend-design: 15 uses
  commit-message-teacher: 3 uses

🔧 Top 10 Most Used Tools:
  Bash: 89
  Edit: 45
  Read: 38
  ...
```

### Monthly Summary (All Months)
```bash
~/.claude/hooks/monthly-plugin-summary.sh
```

Shows overview of all months with tool call counts.

### Monthly Summary (Specific Month)
```bash
~/.claude/hooks/monthly-plugin-summary.sh 2026-02
```

**Example output:**
```
=== Claude Code Plugin Usage - Monthly Summary ===

📅 Month: 2026-02

🔌 Enabled Plugins:
  frontend-design: 15 uses
  playwright: 8 uses

📊 Plugin Breakdown:
  playwright: 8 uses
  ide: 5 uses

✨ Skills Breakdown:
  frontend-design: 15 uses

🔧 Top Tools:
  Bash: 89 uses
  Edit: 45 uses
  ...

📈 Total tool calls: 342
```

## 📊 Visualizations

The tracker includes ASCII bar chart visualizations for quick visual analysis.

### Plugin Comparison Chart (Default)
```bash
~/.claude/hooks/visualize-plugin-usage.sh
```

**Example output:**
```
📊 Plugin Usage Comparison

builtin              ██████████████████████████████████████████████████ 342
playwright           ████████████ 8
ide                  ███████ 5

✨ Skills Usage

frontend-design      ██████████████████████████████████████████████████ 15
commit-msg-teacher   ████████ 3
```

### Daily Trend Chart
```bash
~/.claude/hooks/visualize-plugin-usage.sh --trend
```

Shows daily usage over the last 30 days (or custom range):

```
📈 Daily Usage Trend (2026-01-07 to 2026-02-06)

2026-01-07           ████████████████ 23
2026-01-08           ██████████████████████████ 38
2026-01-09           ████████████ 18
2026-01-10           ██████████████████████████████████████████████████ 72
...
```

**Custom date range:**
```bash
~/.claude/hooks/visualize-plugin-usage.sh --trend --days 7
~/.claude/hooks/visualize-plugin-usage.sh --trend --from 2026-01-01 --to 2026-01-31
```

### Top Tools Chart
```bash
~/.claude/hooks/visualize-plugin-usage.sh --tools
```

Shows the top 20 most-used tools:

```
🔧 Top 20 Most Used Tools

Bash                 ██████████████████████████████████████████████████ 89
Edit                 █████████████████████████ 45
Read                 ████████████████████ 38
Grep                 ███████████████ 28
Write                ████████████ 22
...

Total: 342 tool calls
```

### Monthly Comparison Chart
```bash
~/.claude/hooks/visualize-plugin-usage.sh --monthly
```

Shows month-by-month usage comparison:

```
📅 Monthly Usage Comparison

2025-12              ████████████████████ 145
2026-01              ██████████████████████████████████████████████████ 356
2026-02              ██████████████ 97
```

### Chart Options

```bash
~/.claude/hooks/visualize-plugin-usage.sh --help
```

All available options:
- `(no args)` - Plugin comparison (default)
- `--trend` - Daily usage trend
- `--tools` - Top 20 tools
- `--monthly` - Monthly comparison
- `--from DATE` - Start date for trend (YYYY-MM-DD)
- `--to DATE` - End date for trend (YYYY-MM-DD)
- `--days N` - Number of days for trend (default: 30)

## 🔔 Unused Plugin Alerts

Get macOS notifications when enabled plugins haven't been used in 30+ days, helping you optimize your plugin setup.

### Check for Unused Plugins
```bash
~/.claude/hooks/check-unused-plugins.sh
```

**Example output:**
```
🔍 Checking for unused plugins (threshold: 30 days)...

✓ playwright: used 2 days ago (active)
🔔 Alerted: old-plugin unused for 45 days - consider disabling?
🔔 Alerted: test-plugin has never been used - consider disabling?

📊 Summary: 2 alert(s) sent
```

**macOS notification will appear:**
```
Claude Plugin Alert
old-plugin unused for 45 days - consider disabling?
```

### Alert Options

**Dry-run mode** (preview without sending):
```bash
~/.claude/hooks/check-unused-plugins.sh --dry-run
```

**Custom threshold** (e.g., 7 days):
```bash
~/.claude/hooks/check-unused-plugins.sh --days 7
```

**Force alerts** (bypass 7-day throttling):
```bash
~/.claude/hooks/check-unused-plugins.sh --force
```

### Alert Throttling

To prevent notification spam, alerts are automatically throttled:
- Each plugin is only alerted **once per week** (7-day cooldown)
- Alert history is stored in `~/.claude/plugin-alert-history.json`
- Use `--force` to bypass throttling if needed

### Automation Setup

To run automated checks, set up a cron job or launchd daemon:

**Option 1: Cron (every Sunday at 9am)**
```bash
crontab -e
# Add this line:
0 9 * * 0 ~/.claude/hooks/check-unused-plugins.sh
```

**Option 2: launchd (macOS recommended)**

Create `~/Library/LaunchAgents/com.claude.plugin-checker.plist`:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.claude.plugin-checker</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Users/YOUR_USERNAME/.claude/hooks/check-unused-plugins.sh</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Weekday</key>
        <integer>0</integer>
        <key>Hour</key>
        <integer>9</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
</dict>
</plist>
```

Load the agent:
```bash
launchctl load ~/Library/LaunchAgents/com.claude.plugin-checker.plist
```

## 📁 File Structure

```
~/.claude/
├── hooks/
│   ├── track-plugin-usage.sh        # Main tracking hook
│   ├── view-plugin-stats.sh          # View current stats (text)
│   ├── visualize-plugin-usage.sh     # ASCII bar charts
│   ├── check-unused-plugins.sh       # Alert for unused plugins
│   └── monthly-plugin-summary.sh     # Generate monthly reports
├── plugin-usage.json                 # Summary statistics
├── plugin-usage-history.jsonl        # Detailed event log
├── plugin-alert-history.json         # Alert throttling data
└── settings.json                     # Updated with PostToolUse hook
```

## 🔄 How It Works

1. **PostToolUse Hook**: Runs automatically after every tool execution
2. **Extracts Info**: Tool name, plugin name, timestamp, session ID
3. **Updates Stats**: Increments counters in summary file
4. **Logs Event**: Appends detailed event to history file (JSONL format)

The hook is configured to run asynchronously, so it won't impact Claude's performance.

## 🎯 Use Cases

- **Visual Analysis**: ASCII charts for quick pattern recognition
- **Plugin Optimization**: Get alerted about unused plugins to declutter
- **Compare Plugin Usage**: See which enabled plugins you actually use
- **Trend Analysis**: Spot usage patterns and workflow changes over time
- **Monthly Reports**: Track usage patterns month-by-month
- **Identify Most-Used Tools**: Optimize your workflow
- **Session Analysis**: See tool usage across different sessions
- **ROI Analysis**: Determine which plugins provide the most value

## 🗑️ Uninstall

To remove tracking:

1. Remove the hook from `~/.claude/settings.json`:
```json
{
  "hooks": {
    "PostToolUse": []
  }
}
```

2. Delete the tracking files:
```bash
rm ~/.claude/hooks/track-plugin-usage.sh
rm ~/.claude/hooks/view-plugin-stats.sh
rm ~/.claude/hooks/visualize-plugin-usage.sh
rm ~/.claude/hooks/check-unused-plugins.sh
rm ~/.claude/hooks/monthly-plugin-summary.sh
rm ~/.claude/plugin-usage.json
rm ~/.claude/plugin-usage-history.jsonl
rm ~/.claude/plugin-alert-history.json
```

3. If you set up automated alerts, also remove the launchd agent:
```bash
launchctl unload ~/Library/LaunchAgents/com.claude.plugin-checker.plist
rm ~/Library/LaunchAgents/com.claude.plugin-checker.plist
```

## 📝 Data Format

### Summary File (`plugin-usage.json`)
```json
{
  "tools": {
    "Bash": 89,
    "Edit": 45,
    "mcp__plugin_playwright_playwright__browser_navigate": 3
  },
  "plugins": {
    "builtin": 342,
    "playwright": 8,
    "ide": 5
  },
  "skills": {
    "frontend-design": 15
  }
}
```

### History File (`plugin-usage-history.jsonl`)
```jsonl
{"timestamp":"2026-02-06T10:22:03Z","session_id":"abc123","type":"builtin","name":"builtin","tool":"Edit"}
{"timestamp":"2026-02-06T10:23:15Z","session_id":"abc123","type":"plugin","name":"playwright","tool":"mcp__plugin_playwright_playwright__browser_navigate"}
{"timestamp":"2026-02-06T10:24:30Z","session_id":"abc123","type":"skill","name":"frontend-design","tool":"Skill"}
```

## 🤝 Contributing

Contributions welcome! Feel free to open issues or submit PRs.

## 📄 License

MIT License - feel free to use and modify as needed.

## 🙏 Acknowledgments

Built for the Claude Code community to better understand and optimize plugin usage patterns.
