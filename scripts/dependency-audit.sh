#!/bin/bash
# Dependency Security Auditor
# Checks for typosquatting and suspicious packages

set -e

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'

echo "🔍 Dependency Security Audit"
echo "============================"
echo ""

# Known malicious packages from SANDWORM_MODE campaign
MALICIOUS_PACKAGES=(
    "claud-code"
    "cloude-code"
    "cloude"
    "crypto-locale"
    "crypto-reader-info"
    "detect-cache"
    "format-defaults"
    "hardhta"
    "locale-loader-pro"
    "naniod"
    "node-native-bridge"
    "opencraw"
    "parse-compat"
    "rimarf"
    "scan-store"
    "secp256"
    "suport-color"
    "veim"
    "yarsg"
)

# Common typosquatting targets
TYPOSQUAT_TARGETS=(
    "supports-color:suport-color,support-color"
    "rimraf:rimarf"
    "chalk:chlak,chalck"
    "lodash:lodsh,lodas"
    "express:expres,expresss"
    "react:raect,recat"
    "axios:axois,axioss"
)

ISSUES_FOUND=0

# Check if package.json exists
if [ ! -f "package.json" ]; then
    echo "No package.json found in current directory"
    exit 0
fi

echo "Checking for known malicious packages..."
for pkg in "${MALICIOUS_PACKAGES[@]}"; do
    if grep -q "\"$pkg\"" package.json; then
        echo -e "${RED}🚨 MALICIOUS PACKAGE DETECTED: $pkg${NC}"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
done

if [ $ISSUES_FOUND -eq 0 ]; then
    echo -e "${GREEN}✓ No known malicious packages found${NC}"
fi

echo ""
echo "Checking for typosquatting..."
for target in "${TYPOSQUAT_TARGETS[@]}"; do
    IFS=':' read -r correct typos <<< "$target"
    IFS=',' read -ra TYPO_ARRAY <<< "$typos"
    
    for typo in "${TYPO_ARRAY[@]}"; do
        if grep -q "\"$typo\"" package.json; then
            echo -e "${RED}🚨 POSSIBLE TYPOSQUAT: $typo (should be $correct?)${NC}"
            ISSUES_FOUND=$((ISSUES_FOUND + 1))
        fi
    done
done

echo ""
echo "Checking for suspicious package patterns..."

# Check for packages with obfuscated code indicators
if command -v jq &> /dev/null; then
    # Get all dependencies
    DEPS=$(jq -r '.dependencies // {} | keys[]' package.json 2>/dev/null)
    DEV_DEPS=$(jq -r '.devDependencies // {} | keys[]' package.json 2>/dev/null)
    
    ALL_DEPS="$DEPS $DEV_DEPS"
    
    # Check for suspicious naming patterns
    for dep in $ALL_DEPS; do
        # Check for random-looking names
        if echo "$dep" | grep -qE "^[a-z]{3,6}-[a-z]{3,6}-[a-z]{3,6}$"; then
            echo -e "${YELLOW}⚠ Suspicious name pattern: $dep${NC}"
        fi
        
        # Check for single-character differences from popular packages
        # (This is a simplified check - production tools use edit distance algorithms)
        case "$dep" in
            *-color|*-cache|*-store|*-reader|*-loader|*-bridge)
                echo "  Reviewing: $dep (common suffix pattern)"
                ;;
        esac
    done
fi

echo ""
echo "Checking package-lock.json integrity..."
if [ -f "package-lock.json" ]; then
    # Check for suspicious registry URLs
    if grep -qE "https?://[^/]*workers\.dev" package-lock.json; then
        echo -e "${RED}🚨 Cloudflare Workers registry detected in lockfile${NC}"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
    
    if grep -qE "localhost:4873|localhost:8080" package-lock.json; then
        echo -e "${YELLOW}⚠ Local registry reference in lockfile${NC}"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
    
    echo -e "${GREEN}✓ Lockfile checked${NC}"
else
    echo -e "${YELLOW}⚠ No package-lock.json found - consider using lock files${NC}"
fi

echo ""
echo "Checking for postinstall scripts..."
if command -v jq &> /dev/null; then
    SCRIPTS=$(jq -r '.scripts // {} | to_entries[] | select(.key | contains("install") or contains("postinstall") or contains("preinstall")) | "\(.key): \(.value)"' package.json 2>/dev/null)
    
    if [ -n "$SCRIPTS" ]; then
        echo "Install scripts found:"
        echo "$SCRIPTS" | while read -r line; do
            echo "  $line"
            
            # Check for suspicious patterns in scripts
            if echo "$line" | grep -qE "(curl|wget|eval|base64|python|perl|ruby)"; then
                echo -e "    ${YELLOW}⚠ Potentially suspicious command${NC}"
            fi
        done
    else
        echo -e "${GREEN}✓ No install scripts${NC}"
    fi
fi

echo ""
echo "Checking .npmrc configuration..."
if [ -f ".npmrc" ]; then
    echo "Found .npmrc:"
    
    # Check for ignore-scripts
    if grep -q "ignore-scripts=true" .npmrc; then
        echo -e "  ${GREEN}✓ ignore-scripts=true (good)${NC}"
    else
        echo -e "  ${YELLOW}⚠ ignore-scripts not set - consider adding${NC}"
    fi
    
    # Check for exposed tokens
    if grep -qE "_authToken|_password" .npmrc; then
        echo -e "  ${RED}🚨 Authentication tokens in .npmrc${NC}"
        echo "     Ensure this file is in .gitignore!"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
else
    echo "No .npmrc found"
    echo "  Consider creating one with: ignore-scripts=true"
fi

echo ""
echo "============================"
echo "Summary:"
if [ $ISSUES_FOUND -gt 0 ]; then
    echo -e "${RED}⚠ Issues found: $ISSUES_FOUND${NC}"
    echo ""
    echo "RECOMMENDED ACTIONS:"
    echo "1. Remove any malicious packages immediately"
    echo "2. Review typosquatted packages and replace with correct names"
    echo "3. Run: npm audit"
    echo "4. Run: npx socket-security scan (if available)"
    echo "5. Check node_modules for suspicious files"
    echo "6. Rotate credentials if compromise suspected"
    exit 1
else
    echo -e "${GREEN}✓ No critical issues found${NC}"
    echo ""
    echo "Additional recommendations:"
    echo "  - Run 'npm audit' regularly"
    echo "  - Use 'npm ci' in CI/CD instead of 'npm install'"
    echo "  - Enable Dependabot or Renovate for automated updates"
    echo "  - Consider using Socket Security or Snyk"
    exit 0
fi
