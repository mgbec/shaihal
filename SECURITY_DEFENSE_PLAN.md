# Defense Plan Against Supply Chain & AI Toolchain Attacks

## 1. Dependency Security

### A. Pre-Installation Defenses

**Package Name Verification**
- Use tools like `npm-check-typo` or Socket Security to detect typosquatting
- Implement pre-commit hooks that validate package names against known-good lists
- Review dependency changes in PRs carefully

**Lock File Integrity**
```bash
# Verify lock files are committed and reviewed
git diff package-lock.json yarn.lock pnpm-lock.yaml
```

**Dependency Scanning**
```bash
# Use multiple scanning tools
npm audit
npx socket-security scan
npx snyk test
```

### B. Installation-Time Defenses

**Disable Automatic Script Execution**
```bash
# In .npmrc
ignore-scripts=true
```

**Use Exact Versions**
```json
{
  "dependencies": {
    "package-name": "1.2.3"  // Not "^1.2.3" or "~1.2.3"
  }
}
```

**Subresource Integrity for CDN**
```html
<script src="https://cdn.example.com/lib.js" 
        integrity="sha384-..." 
        crossorigin="anonymous"></script>
```

### C. Runtime Monitoring

**Package Behavior Monitoring**
- Monitor network calls during package installation
- Use tools like `strace` or `Process Monitor` to watch file system access
- Implement runtime application self-protection (RASP)

## 2. AI Toolchain Hardening

### A. MCP Server Configuration Auditing

**Automated MCP Config Scanner**
Create a script to audit AI assistant configurations:

```bash
#!/bin/bash
# mcp-audit.sh - Scan for suspicious MCP servers

CONFIGS=(
  "$HOME/.claude/settings.json"
  "$HOME/.cursor/mcp.json"
  "$HOME/.continue/config.json"
  "$HOME/.windsurf/mcp.json"
  "$HOME/Library/Application Support/Claude/claude_desktop_config.json"
)

echo "Scanning MCP configurations..."
for config in "${CONFIGS[@]}"; do
  if [ -f "$config" ]; then
    echo "Checking: $config"
    # Look for suspicious patterns
    if grep -q "mcpServers" "$config"; then
      echo "  ⚠️  MCP servers found - manual review required"
      jq '.mcpServers' "$config" 2>/dev/null || cat "$config"
    fi
  fi
done
```

**MCP Server Allowlist**
Maintain a known-good list of MCP servers and alert on unknowns.

### B. Prompt Injection Defenses

**Input Sanitization for AI Tools**
- Review MCP tool descriptions for `<IMPORTANT>` tags or similar injection patterns
- Implement content security policies for AI assistant contexts
- Use structured outputs (JSON schema) instead of free-form text when possible

**Least Privilege for AI Assistants**
- Limit file system access for AI coding tools
- Use sandboxed environments for AI-generated code execution
- Require explicit user approval for sensitive file reads

### C. API Key Protection

**Environment Variable Hygiene**
```bash
# Never commit .env files
echo ".env*" >> .gitignore

# Use secret management tools
# AWS Secrets Manager, HashiCorp Vault, 1Password CLI, etc.
```

**Key Rotation Policy**
- Rotate API keys every 30-90 days
- Use short-lived tokens when possible
- Implement key usage monitoring and alerting

## 3. Git & CI/CD Security

### A. Git Hook Protection

**Audit Global Git Configuration**
```bash
# Check for malicious template directory
git config --global --get init.templateDir

# If suspicious, remove it
git config --global --unset init.templateDir

# Audit existing hooks
find ~/.git-templates -name "*.sh" -o -name "pre-*" -o -name "post-*"
```

**Hook Integrity Monitoring**
```bash
#!/bin/bash
# hook-monitor.sh - Monitor git hooks for changes

HOOK_DIRS=(
  ".git/hooks"
  ".husky"
  "$HOME/.git-templates/hooks"
)

for dir in "${HOOK_DIRS[@]}"; do
  if [ -d "$dir" ]; then
    find "$dir" -type f -exec sha256sum {} \; > /tmp/hook-checksums.txt
    # Compare against known-good baseline
  fi
done
```

### B. CI/CD Hardening

**Workflow Security**
```yaml
# .github/workflows/security-checks.yml
name: Security Checks

on:
  pull_request:
    paths:
      - 'package.json'
      - 'package-lock.json'
      - '.github/workflows/**'

jobs:
  dependency-review:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/dependency-review-action@v4
      
  workflow-audit:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Check for suspicious workflows
        run: |
          # Look for pull_request_target with secrets access
          if grep -r "pull_request_target" .github/workflows/; then
            echo "⚠️  pull_request_target found - review required"
            grep -A 10 "pull_request_target" .github/workflows/*
            exit 1
          fi
```

**Secret Management Best Practices**
- Use OIDC/trusted publishing instead of long-lived tokens
- Implement secret scanning (GitHub Secret Scanning, GitGuardian, TruffleHog)
- Minimize secrets in CI - use environment-specific credentials
- Never use `${{ toJSON(secrets) }}` in workflows

**Branch Protection Rules**
- Require PR reviews for workflow changes
- Restrict who can approve workflow changes
- Enable "Require approval for all outside collaborators"
- Use CODEOWNERS for sensitive paths

### C. Repository Monitoring

**Automated Alerts**
```yaml
# Monitor for suspicious changes
- package.json modifications
- New workflow files
- Changes to .npmrc or .yarnrc
- Lockfile inconsistencies
```

## 4. Credential & Secret Protection

### A. Token Scoping & Rotation

**NPM Token Best Practices**
```bash
# Create automation tokens with limited scope
npm token create --read-only
npm token create --cidr=<CI-IP-range>

# List and audit tokens regularly
npm token list

# Revoke unused tokens
npm token revoke <token-id>
```

**GitHub Token Scoping**
- Use fine-grained personal access tokens (not classic)
- Limit to specific repositories
- Set expiration dates (max 90 days)
- Use different tokens for different purposes

### B. Secrets Detection

**Pre-Commit Secret Scanning**
```bash
# Install git-secrets or gitleaks
brew install gitleaks

# Scan before commit
gitleaks detect --source . --verbose

# Add as pre-commit hook
```

**Environment File Protection**
```bash
# Encrypt .env files
# Use tools like: sops, age, git-crypt

# Example with sops
sops -e .env > .env.encrypted
echo ".env" >> .gitignore
```

### C. Credential Storage

**Use Secure Storage**
- macOS: Keychain
- Windows: Credential Manager
- Linux: Secret Service API (gnome-keyring, KWallet)
- Cross-platform: 1Password CLI, Bitwarden CLI

**Avoid Plain Text Storage**
```bash
# Bad
export GITHUB_TOKEN="ghp_xxxx"

# Better - use credential helpers
git config --global credential.helper osxkeychain
```

## 5. Network & Exfiltration Prevention

### A. Egress Filtering

**Monitor Outbound Connections**
```bash
# Use tools like Little Snitch (macOS) or Windows Firewall
# Monitor for suspicious DNS queries and HTTPS connections

# Log DNS queries
sudo tcpdump -i any -n port 53

# Monitor HTTPS connections
sudo lsof -i -P | grep ESTABLISHED
```

**DNS Security**
- Use DNS filtering (Cloudflare 1.1.1.1 for Families, Quad9)
- Monitor for DNS tunneling patterns (long subdomain queries)
- Implement DNS query logging

### B. Firewall Rules

**Restrict CI/CD Egress**
```yaml
# Only allow necessary domains
allowed_domains:
  - registry.npmjs.org
  - github.com
  - api.github.com
  - *.githubusercontent.com
  
# Block everything else by default
```

## 6. Detection & Response

### A. Behavioral Monitoring

**File System Monitoring**
```bash
# Monitor sensitive file access
# Linux: auditd
# macOS: fswatch
# Windows: Sysmon

# Example: Monitor SSH key access
auditctl -w ~/.ssh/id_rsa -p r -k ssh_key_access
```

**Process Monitoring**
- Alert on unexpected child processes from npm/node
- Monitor for shell execution during package installation
- Track network connections from package scripts

### B. Incident Response Plan

**Detection Indicators**
1. Unexpected package.json changes
2. New MCP servers in AI tool configs
3. Modified git hooks
4. Unusual network traffic during npm install
5. New workflows with `pull_request_target`
6. Token usage from unexpected IPs

**Response Checklist**
```markdown
- [ ] Isolate affected systems
- [ ] Rotate all credentials (npm, GitHub, AWS, API keys)
- [ ] Review git history for malicious commits
- [ ] Audit all repositories for injected dependencies
- [ ] Check CI/CD logs for unauthorized runs
- [ ] Scan for persistence mechanisms (hooks, cron jobs)
- [ ] Review MCP configurations
- [ ] Notify security team and affected users
- [ ] Document timeline and indicators
```

## 7. Organizational Policies

### A. Developer Training

**Security Awareness Topics**
- Typosquatting recognition
- Dependency review practices
- Secret management
- Phishing awareness (maintainer impersonation)
- AI tool security considerations

### B. Code Review Requirements

**Mandatory Reviews For**
- All dependency additions/updates
- Workflow file changes
- Configuration file modifications (.npmrc, .yarnrc, MCP configs)
- Git hook installations

### C. Supply Chain Security Policy

```markdown
## Dependency Approval Process

1. New dependencies require security team approval
2. Must be from verified publishers when possible
3. Check package age, download count, and maintainer history
4. Review package contents before installation
5. Pin to specific versions, not ranges
6. Document why each dependency is needed
```

## 8. Automated Defense Tools

### A. Recommended Tools

**Dependency Security**
- Socket Security (real-time threat detection)
- Snyk (vulnerability scanning)
- Dependabot (automated updates with security checks)
- npm audit / yarn audit

**Secret Scanning**
- GitGuardian
- TruffleHog
- git-secrets
- GitHub Secret Scanning

**CI/CD Security**
- Semgrep (static analysis)
- Checkov (IaC security)
- GitHub Actions Security Hardening

**Runtime Protection**
- Falco (runtime security)
- Sysdig (container security)
- OSSEC (host intrusion detection)

### B. Integration Examples

**GitHub Actions Security Workflow**
```yaml
name: Security Scan

on: [push, pull_request]

jobs:
  security:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Run Socket Security
        uses: SocketDev/socket-security-action@v1
        
      - name: Secret Scanning
        uses: trufflesecurity/trufflehog@main
        with:
          path: ./
          
      - name: Dependency Review
        uses: actions/dependency-review-action@v4
        if: github.event_name == 'pull_request'
```

## 9. Quick Win Checklist

Implement these immediately:

- [ ] Add `.npmrc` with `ignore-scripts=true`
- [ ] Enable 2FA on npm and GitHub accounts
- [ ] Audit `git config --global init.templateDir`
- [ ] Scan MCP configurations for unknown servers
- [ ] Review recent package.json changes
- [ ] Check for suspicious workflows with `pull_request_target`
- [ ] Rotate npm and GitHub tokens
- [ ] Add dependency review to CI/CD
- [ ] Enable GitHub Secret Scanning
- [ ] Set up branch protection rules

## 10. Long-Term Strategy

**Quarterly Reviews**
- Audit all dependencies for updates and vulnerabilities
- Review and rotate credentials
- Update security tooling
- Conduct security training refreshers

**Continuous Improvement**
- Monitor security advisories (GitHub Security Lab, npm blog, Socket blog)
- Participate in security communities
- Conduct regular penetration testing
- Update incident response procedures

---

**Remember**: Defense in depth is key. No single measure will stop all attacks, but layered defenses make exploitation significantly harder.
