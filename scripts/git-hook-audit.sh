#!/bin/bash
# Git Hook Security Auditor
# Checks for malicious git hooks and global template directories

set -e

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'

echo "🔍 Git Hook Security Audit"
echo "=========================="
echo ""

ISSUES_FOUND=0

# Check global init.templateDir
echo "Checking global git configuration..."
TEMPLATE_DIR=$(git config --global --get init.templateDir 2>/dev/null || echo "")

if [ -n "$TEMPLATE_DIR" ]; then
    echo -e "${YELLOW}⚠ Global init.templateDir is set: $TEMPLATE_DIR${NC}"
    
    if [ -d "$TEMPLATE_DIR/hooks" ]; then
        echo "  Hooks found in template directory:"
        for hook in "$TEMPLATE_DIR/hooks"/*; do
            if [ -f "$hook" ] && [ -x "$hook" ]; then
                echo -e "    ${RED}🚨 $hook${NC}"
                ISSUES_FOUND=$((ISSUES_FOUND + 1))
                
                # Check for suspicious patterns
                if grep -qE "(drainHotline|SANDWORM|exfil|base64|eval)" "$hook" 2>/dev/null; then
                    echo -e "       ${RED}MALICIOUS PATTERNS DETECTED${NC}"
                fi
            fi
        done
        
        echo ""
        echo "  To remove global template directory:"
        echo "    git config --global --unset init.templateDir"
    fi
else
    echo -e "${GREEN}✓ No global init.templateDir set${NC}"
fi

echo ""

# Check current repository hooks
if [ -d ".git" ]; then
    echo "Checking current repository hooks..."
    
    if [ -d ".git/hooks" ]; then
        HOOK_COUNT=0
        for hook in .git/hooks/*; do
            # Skip .sample files
            if [[ "$hook" == *.sample ]]; then
                continue
            fi
            
            if [ -f "$hook" ] && [ -x "$hook" ]; then
                HOOK_COUNT=$((HOOK_COUNT + 1))
                echo "  Found: $(basename "$hook")"
                
                # Check for suspicious patterns
                if grep -qE "(drainHotline|SANDWORM|exfil|base64.*eval|require.*crypto|dns\.resolve)" "$hook" 2>/dev/null; then
                    echo -e "    ${RED}🚨 SUSPICIOUS PATTERNS DETECTED${NC}"
                    ISSUES_FOUND=$((ISSUES_FOUND + 1))
                    
                    # Show first few suspicious lines
                    echo "    Suspicious content:"
                    grep -nE "(drainHotline|SANDWORM|exfil|base64.*eval)" "$hook" | head -3 | sed 's/^/      /'
                fi
                
                # Check for .original backup (sign of hook replacement)
                if [ -f "${hook}.original" ]; then
                    echo -e "    ${YELLOW}⚠ Backup file exists: ${hook}.original${NC}"
                    echo "      This may indicate hook replacement"
                    ISSUES_FOUND=$((ISSUES_FOUND + 1))
                fi
            fi
        done
        
        if [ $HOOK_COUNT -eq 0 ]; then
            echo -e "${GREEN}✓ No active hooks found${NC}"
        fi
    fi
    
    # Check Husky hooks
    if [ -d ".husky" ]; then
        echo ""
        echo "Checking Husky hooks..."
        for hook in .husky/*; do
            if [ -f "$hook" ] && [ -x "$hook" ]; then
                echo "  Found: $(basename "$hook")"
                
                if grep -qE "(drainHotline|SANDWORM|exfil|base64.*eval)" "$hook" 2>/dev/null; then
                    echo -e "    ${RED}🚨 SUSPICIOUS PATTERNS DETECTED${NC}"
                    ISSUES_FOUND=$((ISSUES_FOUND + 1))
                fi
            fi
        done
    fi
else
    echo "Not in a git repository - skipping repository hook check"
fi

echo ""

# Check common hook locations in home directory
echo "Checking for suspicious hook directories..."
SUSPICIOUS_DIRS=(
    "$HOME/.git-templates"
    "$HOME/.githooks"
)

for dir in "${SUSPICIOUS_DIRS[@]}"; do
    if [ -d "$dir/hooks" ]; then
        echo -e "${YELLOW}⚠ Found: $dir/hooks${NC}"
        ls -la "$dir/hooks" | grep -v "^total" | grep -v "^d" | sed 's/^/  /'
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
done

echo ""

# Check for persistence in shell profiles
echo "Checking shell profiles for git hook persistence..."
PROFILES=(
    "$HOME/.bashrc"
    "$HOME/.bash_profile"
    "$HOME/.zshrc"
    "$HOME/.profile"
)

for profile in "${PROFILES[@]}"; do
    if [ -f "$profile" ]; then
        if grep -qE "(init\.templateDir|git.*config.*global)" "$profile" 2>/dev/null; then
            echo -e "${YELLOW}⚠ Git config commands found in: $profile${NC}"
            grep -nE "(init\.templateDir|git.*config.*global)" "$profile" | sed 's/^/  /'
            ISSUES_FOUND=$((ISSUES_FOUND + 1))
        fi
    fi
done

echo ""
echo "=========================="
echo "Summary:"
if [ $ISSUES_FOUND -gt 0 ]; then
    echo -e "${RED}⚠ Issues found: $ISSUES_FOUND${NC}"
    echo ""
    echo "RECOMMENDED ACTIONS:"
    echo "1. Review all flagged hooks for malicious code"
    echo "2. Remove suspicious hooks: rm .git/hooks/<hook-name>"
    echo "3. Unset global template: git config --global --unset init.templateDir"
    echo "4. Check shell profiles for persistence mechanisms"
    echo "5. Rotate credentials if compromise suspected"
    exit 1
else
    echo -e "${GREEN}✓ No issues found${NC}"
    exit 0
fi
