#!/bin/bash
# Setup GitHub organization webhooks

set -e

if [ -z "$GITHUB_TOKEN" ]; then
    echo "Error: GITHUB_TOKEN environment variable not set"
    exit 1
fi

if [ -z "$GITHUB_ORG" ]; then
    echo "Error: GITHUB_ORG environment variable not set"
    exit 1
fi

if [ -z "$LAMBDA_URL" ]; then
    echo "Error: LAMBDA_URL environment variable not set"
    exit 1
fi

echo "Setting up GitHub organization webhook..."
echo "Organization: $GITHUB_ORG"
echo "Lambda URL: $LAMBDA_URL"
echo ""

# Create organization webhook
curl -X POST \
  -H "Authorization: Bearer $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  "https://api.github.com/orgs/$GITHUB_ORG/hooks" \
  -d @- <<EOF
{
  "name": "web",
  "active": true,
  "events": [
    "pull_request",
    "push",
    "repository"
  ],
  "config": {
    "url": "$LAMBDA_URL",
    "content_type": "json",
    "insecure_ssl": "0"
  }
}
EOF

echo ""
echo "✅ Webhook configured"
