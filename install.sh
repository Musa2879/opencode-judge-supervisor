#!/usr/bin/env bash
# Super-Judge Plugin — One-click installer
# Copies plugin files to ~/.config/opencode/ and installs dependencies

set -euo pipefail

PLUGIN_DIR="$HOME/.config/opencode/plugins/judge-supervisor"
AGENTS_DIR="$HOME/.config/opencode/agents"
COMMANDS_DIR="$HOME/.config/opencode/commands"

echo "📦 Installing Super-Judge plugin..."

# Create target directories
mkdir -p "$PLUGIN_DIR"
mkdir -p "$AGENTS_DIR"
mkdir -p "$COMMANDS_DIR"

# Copy plugin files
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cp "$SCRIPT_DIR/index.ts" "$PLUGIN_DIR/index.ts"
cp "$SCRIPT_DIR/package.json" "$PLUGIN_DIR/package.json"
cp "$SCRIPT_DIR/agents/judge.md" "$AGENTS_DIR/judge.md"
cp "$SCRIPT_DIR/commands/judge.md" "$COMMANDS_DIR/judge.md"

echo "✅ Files copied to ~/.config/opencode/"

# Install dependencies
echo "📥 Installing dependencies..."
cd "$PLUGIN_DIR"
if command -v bun &> /dev/null; then
    bun install
elif command -v npm &> /dev/null; then
    npm install
elif command -v pnpm &> /dev/null; then
    pnpm install
else
    echo "⚠️  No package manager found (bun/npm/pnpm). Please run 'bun install' manually in $PLUGIN_DIR"
    exit 1
fi

echo ""
echo "🎉 Super-Judge installed successfully!"
echo ""
echo "Next steps:"
echo "  1. Add the plugin to your ~/.config/opencode/opencode.json:"
echo '     "plugins": ["file://<HOME>/.config/opencode/plugins/judge-supervisor"]'
echo "  2. Set your default model (Executor) in opencode.json, e.g.:"
echo '     "model": "nvidia/nvidia/nemotron-3-ultra-550b-a55b"'
echo "  3. Ensure NVIDIA_API_KEY is set (for Kimi + Nemotron models)"
echo "  4. Run 'opencode reload' or restart OpenCode"
echo ""
echo "Usage:"
echo "  - Just chat normally — Super-Judge runs automatically on every task"
echo "  - Run '/judge' for manual repository audit"
echo "  - Run '/judge проверь безопасность' for focused security audit"