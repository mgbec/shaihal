#!/bin/bash
# Roll out security workflows to all repositories

set -e

if [ -z "$GITHUB_TOKEN" ]; then
    echo "Error: GITHUB_TOKEN environment variable not set"
    exit 1
fi

if [ -z "$GITHUB_ORG" ]; then
    echo "Error: GITHUB_ORG environment variable not set"
    exit 1
fi

echo "🔄 Rolling out security workflows to all repositories"
echo "Organization: $GITHUB_ORG"
echo ""

# Get all repositories
REPOS=$(curl -s -H "Authorization: Bearer $GITHUB_TOKEN" \
  "https://api.github.com/orgs/$GITHUB_ORG/repos?per_page=100" | \
  jq -r '.[].name')

TOTAL=$(echo "$REPOS" | wc -l)
CURRENT=0

for repo in $REPOS; do
    CURRENT=$((CURRENT + 1))
    echo "[$CURRENT/$TOTAL] Processing $repo..."
    
    # Check if repo has package.json
    HAS_PACKAGE=$(curl -s -o /dev/null -w "%{http_code}" \
      -H "Authorization: Bearer $GITHUB_TOKEN" \
      "https://api.github.com/repos/$GITHUB_ORG/$repo/contents/package.json")
    
    if [ "$HAS_PACKAGE" != "200" ]; then
        echo "  ⏭️  Skipping (no package.json)"
        continue
    fi
    
    # Create .github/workflows directory if needed
    curl -s -X PUT \
      -H "Authorization: Bearer $GITHUB_TOKEN" \
      -H "Accept: application/vnd.github.v3+json" \
      "https://api.github.com/repos/$GITHUB_ORG/$repo/contents/.github/workflows/security-audit.yml" \
      -d @- <<EOF
{
  "message": "Add supply chain security workflow",
  "content": "$(base64 -w 0 < ../.github/workflows/security-audit.yml)"
}
EOF
    
    echo "  ✅ Security workflow added"
    
    # Add .npmrc if missing
    HAS_NPMRC=$(curl -s -o /dev/null -w "%{http_code}" \
      -H "Authorization: Bearer $GITHUB_TOKEN" \
      "https://api.github.com/repos/$GITHUB_ORG/$repo/contents/.npmrc")
    
    if [ "$HAS_NPMRC" != "200" ]; then
        curl -s -X PUT \
          -H "Authorization: Bearer $GITHUB_TOKEN" \
          -H "Accept: application/vnd.github.v3+json" \
          "https://api.github.com/repos/$GITHUB_ORG/$repo/contents/.npmrc" \
          -d @- <<EOF
{
  "message": "Add secure npm configuration",
  "content": "$(base64 -w 0 < ../.npmrc.example)"
}
EOF
        echo "  ✅ .npmrc added"
    fi
    
    sleep 1  # Rate limiting
done

echo ""
echo "✅ Rollout complete: $TOTAL repositories processed"
