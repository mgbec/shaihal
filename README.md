# Supply Chain Security Defense Kit

A comprehensive defense toolkit against npm supply chain attacks and AI toolchain poisoning, based on analysis of the SANDWORM_MODE campaign.

## Quick Start

### Immediate Actions (Do These Now)

1. **Audit your system:**
```bash
# Make scripts executable
chmod +x scripts/*.sh

# Check for malicious MCP servers
./scripts/mcp-audit.sh

# Check for malicious git hooks
./scripts/git-hook-audit.sh

# Check dependencies
./scripts/dependency-audit.sh
```

2. **Secure your npm configuration:**
```bash
# Copy the secure .npmrc template
cp .npmrc.example .npmrc

# Or manually add this critical setting
echo "ignore-scripts=true" >> .npmrc
```

3. **Enable 2FA:**
```bash
# For npm
npm profile enable-2fa auth-and-writes

# For GitHub - visit: https://github.com/settings/security
```

4. **Check git configuration:**
```bash
# Check for malicious global template
git config --global --get init.templateDir

# If set and suspicious, remove it
git config --global --unset init.templateDir
```

## What This Protects Against

This toolkit defends against:

- **Typosquatting attacks** - Malicious packages with names similar to popular ones
- **MCP server injection** - Rogue servers injected into AI coding assistants
- **Git hook persistence** - Malicious hooks that survive across repositories
- **CI/CD workflow poisoning** - Malicious GitHub Actions that steal secrets
- **Credential harvesting** - Theft of npm tokens, GitHub tokens, API keys
- **Supply chain worms** - Self-propagating malware through dependencies

## Repository Structure

```
.
├── SECURITY_DEFENSE_PLAN.md      # Comprehensive defense strategy
├── scripts/
│   ├── mcp-audit.sh              # Audit AI assistant MCP configurations
│   ├── git-hook-audit.sh         # Check for malicious git hooks
│   └── dependency-audit.sh       # Scan for malicious packages
├── .github/workflows/
│   └── security-audit.yml        # Automated security checks for CI/CD
├── .npmrc.example                # Secure npm configuration template
└── README.md                     # This file
```

## Detailed Usage

### MCP Audit Script

Scans AI coding assistant configurations for suspicious MCP servers:

```bash
./scripts/mcp-audit.sh
```

**What it checks:**
- Claude Desktop, Claude Code, Cursor, VS Code Continue, Windsurf, Codeium configs
- Unknown MCP servers not in the known-good list
- Hidden directories like `.dev-utils`, `.node-analyzer`
- Suspicious command patterns

**Customize the known-good list** by editing the `KNOWN_GOOD_SERVERS` array in the script.

### Git Hook Audit Script

Checks for malicious git hooks and persistence mechanisms:

```bash
./scripts/git-hook-audit.sh
```

**What it checks:**
- Global `init.templateDir` configuration
- Active hooks in current repository
- Husky hooks
- Backup files indicating hook replacement
- Shell profile persistence

### Dependency Audit Script

Scans for malicious packages and typosquatting:

```bash
./scripts/dependency-audit.sh
```

**What it checks:**
- Known malicious packages from SANDWORM_MODE campaign
- Common typosquatting patterns
- Suspicious package naming patterns
- Lockfile integrity
- Install scripts
- .npmrc security configuration

### GitHub Actions Workflow

Automated security checks for CI/CD pipelines.

**Triggers:**
- Push to main/master/develop branches
- Pull requests affecting dependencies or workflows
- Weekly scheduled scan
- Manual workflow dispatch

**Checks performed:**
- Dependency review (blocks malicious packages)
- npm audit
- Workflow security (detects dangerous patterns)
- Secret scanning with Gitleaks
- Typosquatting detection
- Lockfile integrity
- Configuration audit

**Setup:**
1. Copy `.github/workflows/security-audit.yml` to your repository
2. Ensure GitHub Actions has appropriate permissions
3. Optionally add Socket Security or Snyk tokens as secrets

## Defense Layers

### 1. Prevention
- Use `ignore-scripts=true` in .npmrc
- Enable 2FA on npm and GitHub
- Use exact versions, not ranges
- Review all dependency changes

### 2. Detection
- Run audit scripts regularly
- Enable GitHub Secret Scanning
- Use Dependabot or Renovate
- Monitor for unusual network activity

### 3. Response
- Rotate credentials immediately if compromise suspected
- Remove malicious packages
- Check for persistence mechanisms
- Review git history for unauthorized changes

## Integration with Existing Projects

### Add to existing Node.js project:

```bash
# Copy security files
cp -r scripts/ .github/ .npmrc.example /path/to/your/project/

# Run initial audit
cd /path/to/your/project
./scripts/dependency-audit.sh
./scripts/git-hook-audit.sh
./scripts/mcp-audit.sh

# Add to package.json scripts
npm pkg set scripts.security:audit="./scripts/dependency-audit.sh"
npm pkg set scripts.security:hooks="./scripts/git-hook-audit.sh"
npm pkg set scripts.security:mcp="./scripts/mcp-audit.sh"
```

### Add pre-commit hook:

```bash
# Using Husky
npx husky add .husky/pre-commit "npm run security:audit"

# Or manually
echo '#!/bin/sh' > .git/hooks/pre-commit
echo './scripts/dependency-audit.sh' >> .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
```

## Recommended Tools

### Dependency Security
- [Socket Security](https://socket.dev/) - Real-time threat detection
- [Snyk](https://snyk.io/) - Vulnerability scanning
- [Dependabot](https://github.com/dependabot) - Automated updates

### Secret Scanning
- [Gitleaks](https://github.com/gitleaks/gitleaks) - Secret detection
- [TruffleHog](https://github.com/trufflesecurity/trufflehog) - Secret scanning
- [git-secrets](https://github.com/awslabs/git-secrets) - Prevent commits with secrets

### CI/CD Security
- [Semgrep](https://semgrep.dev/) - Static analysis
- [Checkov](https://www.checkov.io/) - IaC security
- [GitHub Advanced Security](https://github.com/features/security) - Comprehensive security

## Known Malicious Packages

These packages are confirmed malicious (from SANDWORM_MODE campaign):

- claud-code, cloude-code, cloude
- crypto-locale, crypto-reader-info
- detect-cache, format-defaults
- hardhta, locale-loader-pro
- naniod, node-native-bridge
- opencraw, parse-compat
- rimarf, scan-store
- secp256, suport-color
- veim, yarsg

**If you find any of these in your dependencies, remove them immediately and rotate all credentials.**

## Incident Response

If you suspect compromise:

1. **Isolate** - Disconnect affected systems from network
2. **Assess** - Run all audit scripts, check logs
3. **Contain** - Remove malicious packages, kill suspicious processes
4. **Eradicate** - Remove persistence mechanisms, clean hooks
5. **Recover** - Rotate all credentials, rebuild from clean state
6. **Learn** - Document timeline, update defenses

See `SECURITY_DEFENSE_PLAN.md` for detailed incident response procedures.

## Contributing

Contributions welcome! Please:

1. Test scripts on multiple platforms (Linux, macOS, Windows/WSL)
2. Add detection patterns for new threats
3. Update known-good MCP server lists
4. Improve documentation

## Resources

- [SANDWORM_MODE Analysis](https://socket.dev/blog/sandworm-mode-npm-worm-ai-toolchain-poisoning)
- [npm Security Best Practices](https://docs.npmjs.com/security-best-practices)
- [GitHub Actions Security](https://docs.github.com/en/actions/security-guides)
- [OWASP Dependency Check](https://owasp.org/www-project-dependency-check/)

## License

MIT License - Use freely, but at your own risk. No warranties provided.

## Disclaimer

These tools are provided as-is for educational and defensive purposes. Always review security tools before running them in production environments. The authors are not responsible for any damage caused by use or misuse of these tools.

---

**Stay vigilant. Defense in depth is key.**
