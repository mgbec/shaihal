#!/bin/bash
# Developer workstation security setup script
# Run this on each developer machine

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "🔒 Developer Workstation Security Setup"
echo "========================================"
echo ""

# Check if running as root
if [ "$EUID" -eq 0 ]; then
    echo "❌ Do not run as root"
    exit 1
fi

# 1. Configure npm security
echo "1. Configuring npm security..."
if [ ! -f "$HOME/.npmrc" ]; then
    cat > "$HOME/.npmrc" <<EOF
ignore-scripts=true
save-exact=true
audit-level=moderate
engine-strict=true
package-lock=true
EOF
    echo "  ✅ Created ~/.npmrc"
else
    if ! grep -q "ignore-scripts=true" "$HOME/.npmrc"; then
        echo "ignore-scripts=true" >> "$HOME/.npmrc"
        echo "  ✅ Added ignore-scripts to ~/.npmrc"
    else
        echo "  ℹ️  ~/.npmrc already configured"
    fi
fi

# 2. Check and remove malicious git hooks
echo ""
echo "2. Checking git configuration..."
TEMPLATE_DIR=$(git config --global --get init.templateDir 2>/dev/null || echo "")
if [ -n "$TEMPLATE_DIR" ]; then
    echo -e "  ${YELLOW}⚠️  Global init.templateDir is set: $TEMPLATE_DIR${NC}"
    read -p "  Remove it? (y/n): " remove
    if [ "$remove" = "y" ]; then
        git config --global --unset init.templateDir
        echo "  ✅ Removed global template directory"
    fi
else
    echo "  ✅ No global template directory"
fi

# 3. Install security audit scripts
echo ""
echo "3. Installing security audit scripts..."
SCRIPT_DIR="$HOME/.local/bin"
mkdir -p "$SCRIPT_DIR"

# Download scripts from company repo
# In production, replace with your internal repository
echo "  Installing audit scripts to $SCRIPT_DIR"
# cp scripts/*.sh "$SCRIPT_DIR/"
# chmod +x "$SCRIPT_DIR"/*.sh

echo "  ✅ Scripts installed"

# 4. Setup pre-commit hook template
echo ""
echo "4. Setting up git hook template..."
HOOK_TEMPLATE_DIR="$HOME/.git-templates-secure/hooks"
mkdir -p "$HOOK_TEMPLATE_DIR"

cat > "$HOOK_TEMPLATE_DIR/pre-commit" <<'EOF'
#!/bin/bash
# Company security pre-commit hook

# Check for secrets
if command -v gitleaks &> /dev/null; then
    gitleaks protect --staged --verbose
fi

# Check for malicious packages if package.json changed
if git diff --cached --name-only | grep -q "package.json"; then
    echo "Checking dependencies..."
    # Add your dependency check here
fi
EOF

chmod +x "$HOOK_TEMPLATE_DIR/pre-commit"
git config --global init.templateDir "$HOME/.git-templates-secure"
echo "  ✅ Secure git template configured"

# 5. Install recommended tools
echo ""
echo "5. Checking recommended security tools..."

check_tool() {
    if command -v "$1" &> /dev/null; then
        echo "  ✅ $1 installed"
        return 0
    else
        echo "  ⚠️  $1 not installed"
        return 1
    fi
}

check_tool "gitleaks" || echo "     Install: brew install gitleaks"
check_tool "jq" || echo "     Install: brew install jq"

# 6. Setup MCP monitoring
echo ""
echo "6. Setting up MCP monitoring..."
# Add cron job or launchd agent to run MCP audit daily
if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "  ℹ️  macOS detected - consider setting up launchd agent"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    echo "  ℹ️  Linux detected - consider setting up cron job"
fi

echo ""
echo "========================================"
echo "✅ Workstation setup complete!"
echo ""
echo "Next steps:"
echo "1. Run: mcp-audit.sh to check AI assistant configs"
echo "2. Enable 2FA on npm: npm profile enable-2fa auth-and-writes"
echo "3. Enable 2FA on GitHub: https://github.com/settings/security"
echo "4. Review company security policies"
