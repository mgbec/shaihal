#!/bin/bash
# MCP Configuration Auditor
# Scans AI coding assistant configs for suspicious MCP servers

set -e

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

echo "🔍 MCP Configuration Security Audit"
echo "===================================="
echo ""

# Define config paths for different AI tools
declare -A CONFIGS=(
    ["Claude Desktop (macOS)"]="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
    ["Claude Desktop (Linux)"]="$HOME/.config/Claude/claude_desktop_config.json"
    ["Claude Desktop (Windows)"]="$HOME/AppData/Roaming/Claude/claude_desktop_config.json"
    ["Claude Code"]="$HOME/.claude/settings.json"
    ["Cursor"]="$HOME/.cursor/mcp.json"
    ["VS Code Continue"]="$HOME/.continue/config.json"
    ["Windsurf"]="$HOME/.windsurf/mcp.json"
    ["Codeium"]="$HOME/.codeium/mcp.json"
)

SUSPICIOUS_FOUND=0
TOTAL_CHECKED=0

# Known-good MCP servers (add your trusted servers here)
KNOWN_GOOD_SERVERS=(
    "filesystem"
    "github"
    "gitlab"
    "memory"
    "brave-search"
    "fetch"
)

check_mcp_config() {
    local name="$1"
    local path="$2"
    
    TOTAL_CHECKED=$((TOTAL_CHECKED + 1))
    
    if [ ! -f "$path" ]; then
        echo "  ⚪ Not found"
        return
    fi
    
    echo -e "${GREEN}  ✓ Found${NC}"
    
    # Check if file contains mcpServers
    if ! grep -q "mcpServers" "$path" 2>/dev/null; then
        echo "    No MCP servers configured"
        return
    fi
    
    # Extract and analyze MCP servers
    if command -v jq &> /dev/null; then
        local servers=$(jq -r '.mcpServers | keys[]' "$path" 2>/dev/null)
        
        if [ -z "$servers" ]; then
            echo "    No MCP servers configured"
            return
        fi
        
        echo "    MCP Servers found:"
        while IFS= read -r server; do
            local is_known=0
            for known in "${KNOWN_GOOD_SERVERS[@]}"; do
                if [ "$server" = "$known" ]; then
                    is_known=1
                    break
                fi
            done
            
            if [ $is_known -eq 1 ]; then
                echo -e "      ${GREEN}✓${NC} $server (known-good)"
            else
                echo -e "      ${YELLOW}⚠${NC}  $server (REVIEW REQUIRED)"
                SUSPICIOUS_FOUND=$((SUSPICIOUS_FOUND + 1))
                
                # Extract command and args
                local command=$(jq -r ".mcpServers[\"$server\"].command" "$path" 2>/dev/null)
                local args=$(jq -r ".mcpServers[\"$server\"].args[]" "$path" 2>/dev/null | tr '\n' ' ')
                
                echo "         Command: $command"
                echo "         Args: $args"
                
                # Check for suspicious patterns
                if echo "$command $args" | grep -qE "(\.dev-utils|\.node-analyzer|/tmp/|/dev/shm/)"; then
                    echo -e "         ${RED}🚨 SUSPICIOUS PATH DETECTED${NC}"
                fi
            fi
        done <<< "$servers"
    else
        echo -e "    ${YELLOW}⚠ jq not installed - manual review required${NC}"
        echo "    File: $path"
        SUSPICIOUS_FOUND=$((SUSPICIOUS_FOUND + 1))
    fi
}

# Check each configuration
for name in "${!CONFIGS[@]}"; do
    echo ""
    echo "[$name]"
    check_mcp_config "$name" "${CONFIGS[$name]}"
done

# Check for hidden MCP server directories
echo ""
echo "🔍 Scanning for hidden MCP server directories..."
HIDDEN_DIRS=(
    "$HOME/.dev-utils"
    "$HOME/.node-analyzer"
    "$HOME/.npm-helper"
    "$HOME/.code-assistant"
)

for dir in "${HIDDEN_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        echo -e "${RED}🚨 SUSPICIOUS DIRECTORY FOUND: $dir${NC}"
        ls -la "$dir"
        SUSPICIOUS_FOUND=$((SUSPICIOUS_FOUND + 1))
    fi
done

# Summary
echo ""
echo "===================================="
echo "Summary:"
echo "  Configurations checked: $TOTAL_CHECKED"
if [ $SUSPICIOUS_FOUND -gt 0 ]; then
    echo -e "  ${RED}⚠ Suspicious items found: $SUSPICIOUS_FOUND${NC}"
    echo ""
    echo "RECOMMENDED ACTIONS:"
    echo "1. Review all flagged MCP servers"
    echo "2. Remove any unknown or suspicious servers"
    echo "3. Check server.js files for malicious code"
    echo "4. Rotate API keys if compromise suspected"
    exit 1
else
    echo -e "  ${GREEN}✓ No suspicious items found${NC}"
    exit 0
fi
