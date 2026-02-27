# Enterprise Supply Chain Security Implementation

Complete enterprise-scale implementation of supply chain security defenses for medium-sized software development companies using Terraform, AWS, and GitHub.

## Overview

This implementation provides:
- **Automated threat detection** via Lambda functions and GitHub webhooks
- **Organization-wide enforcement** through GitHub rulesets and branch protection
- **Centralized monitoring** with CloudWatch, S3, and Athena
- **Developer workstation security** with automated setup scripts
- **Incident response automation** with SNS alerting and auto-remediation
- **Compliance reporting** and audit trails

## Architecture

```
GitHub Organization → Webhooks → Lambda Scanner → S3 Logs
                                      ↓
                                  SNS Alerts → Security Team
                                      ↓
                              Auto-Remediation
```

## Quick Start

### Prerequisites

- AWS Account with admin access
- GitHub Organization with admin access
- Terraform >= 1.0
- AWS CLI configured
- Node.js >= 20

### 1. Clone and Configure

```bash
git clone <your-repo>
cd supply-chain-security

# Copy and customize variables
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
vim terraform/terraform.tfvars
```

### 2. Deploy Infrastructure

```bash
cd deployment
chmod +x *.sh
./deploy.sh
```

### 3. Configure GitHub

```bash
export GITHUB_ORG="your-org"
export GITHUB_TOKEN="ghp_xxx"
export LAMBDA_URL=$(cd terraform && terraform output -raw lambda_function_url)

./setup-github-webhooks.sh
```

### 4. Roll Out to Repositories

```bash
./rollout-to-repos.sh
```

### 5. Setup Developer Workstations

```bash
# Distribute to developers
curl -fsSL https://internal.company.com/setup-workstation.sh | bash
```

## Repository Structure

```
.
├── terraform/                    # Infrastructure as Code
│   ├── main.tf                  # Provider configuration
│   ├── variables.tf             # Input variables
│   ├── github-org-security.tf   # GitHub org settings
│   ├── github-rulesets.tf       # Branch protection rules
│   ├── aws-lambda-scanner.tf    # Lambda functions
│   ├── aws-monitoring.tf        # CloudWatch, S3, SNS
│   ├── aws-secrets.tf           # Secrets Manager
│   └── outputs.tf               # Output values
│
├── lambda/                       # Lambda function code
│   └── dependency-scanner/
│       ├── index.js             # Main handler
│       └── package.json         # Dependencies
│
├── deployment/                   # Deployment scripts
│   ├── deploy.sh                # Main deployment
│   ├── setup-github-webhooks.sh # GitHub integration
│   └── rollout-to-repos.sh      # Repository rollout
│
├── workstation/                  # Developer workstation setup
│   └── setup-developer-workstation.sh
│
├── scripts/                      # Security audit scripts
│   ├── mcp-audit.sh             # MCP configuration audit
│   ├── git-hook-audit.sh        # Git hook security
│   └── dependency-audit.sh      # Dependency scanning
│
├── .github/workflows/            # GitHub Actions templates
│   └── security-audit.yml       # Security workflow
│
├── docs/                         # Documentation
│   ├── RUNBOOK.md               # Operations runbook
│   ├── POLICIES.md              # Security policies
│   └── TRAINING.md              # Training materials
│
├── ENTERPRISE_IMPLEMENTATION.md  # Detailed implementation plan
├── SECURITY_DEFENSE_PLAN.md     # Defense strategy
└── README.md                     # This file
```

## Key Features

### 1. Automated Dependency Scanning

- Scans all PRs for malicious packages
- Detects typosquatting attempts
- Checks for known vulnerabilities
- Blocks merges with critical issues

### 2. Workflow Security

- Detects dangerous workflow patterns
- Prevents secret exfiltration
- Enforces approval requirements
- Monitors for suspicious changes

### 3. MCP Server Protection

- Audits AI assistant configurations
- Detects rogue MCP servers
- Monitors for prompt injection
- Protects API keys

### 4. Git Hook Security

- Prevents malicious hook installation
- Audits global git configuration
- Detects persistence mechanisms
- Removes compromised hooks

### 5. Centralized Monitoring

- Real-time threat detection
- Audit trail in S3
- CloudWatch dashboards
- SNS alerting

### 6. Incident Response

- Automated threat blocking
- PR commenting with details
- Security team notifications
- Auto-remediation for common issues

## Configuration

### Terraform Variables

```hcl
# terraform/terraform.tfvars
aws_region           = "us-east-1"
environment          = "prod"
github_organization  = "your-company"
security_team_emails = ["security@company.com"]

# Set via environment variables:
# export TF_VAR_github_token="ghp_xxx"
# export TF_VAR_slack_webhook_url="https://hooks.slack.com/xxx"
```

### GitHub Organization Settings

Automatically configured via Terraform:
- 2FA required for all members
- Secret scanning enabled
- Dependabot enabled
- Branch protection rules
- Workflow approval requirements

### Lambda Environment Variables

```bash
MALICIOUS_PACKAGES  # JSON array of known malicious packages
SNS_TOPIC_ARN      # SNS topic for alerts
S3_BUCKET          # S3 bucket for logs
GITHUB_SECRET_ARN  # Secrets Manager ARN for GitHub token
```

## Operations

### Daily Operations

**Automated**:
- Scan all PRs for threats
- Monitor for secret exposures
- Check workflow security
- Update threat intelligence

**Manual** (15-30 min):
- Review high-severity alerts
- Triage new incidents
- Update documentation

### Weekly Operations

- Review metrics and trends
- Update malicious package list
- Plan remediation for open issues
- Team sync on incidents

### Monthly Operations

- Compliance audit (sample)
- Rotate credentials
- Update training materials
- Generate executive report

See [RUNBOOK.md](docs/RUNBOOK.md) for detailed procedures.

## Monitoring & Alerting

### CloudWatch Dashboards

Access at: AWS Console → CloudWatch → Dashboards → SupplyChainSecurity

**Metrics**:
- Threats detected per day
- Scan success rate
- Lambda execution time
- Alert volume

### SNS Alerts

**Critical** (immediate):
- Malicious package detected
- Secret exposure
- Workflow security violation

**High** (1 hour):
- High severity vulnerability
- Suspicious activity pattern

**Medium** (4 hours):
- Medium severity vulnerability
- Configuration drift

### Log Analysis

Query logs with Athena:
```sql
SELECT * FROM security_logs
WHERE date = '2024-01-01'
  AND array_size(threats) > 0;
```

## Incident Response

### Severity Levels

- **P0**: Active exploitation, data breach (immediate response)
- **P1**: Malicious package in production (1 hour response)
- **P2**: Malicious package in non-production (4 hour response)
- **P3**: Vulnerability in dependency (1 day response)

### Response Procedures

See [RUNBOOK.md](docs/RUNBOOK.md) for detailed procedures.

**Quick Reference**:
1. Assess impact and severity
2. Contain the threat
3. Notify stakeholders
4. Investigate root cause
5. Eradicate malicious code
6. Recover systems
7. Document and learn

## Cost Analysis

### Monthly Costs (50 developers)

**AWS Infrastructure**: ~$110/month
- Lambda: $50
- S3: $20
- CloudWatch: $30
- Secrets Manager: $10

**GitHub Advanced Security**: $2,450/month
- $49/user/month × 50 users

**Optional Tools**: $100-1,000/month
- Socket Security, Snyk, PagerDuty

**Total**: $2,660 - $3,560/month

### ROI

**Cost of Prevention**: ~$40K/year
**Cost of Single Breach**: $1M - $10M average

**Break-even**: Preventing one incident pays for years of operation.

## Compliance

### Audit Checklist

**GitHub Organization**:
- ✅ 2FA required
- ✅ Secret scanning enabled
- ✅ Dependabot enabled
- ✅ Branch protection configured

**Repositories**:
- ✅ Security workflow present
- ✅ .npmrc configured
- ✅ No secrets in code
- ✅ Dependencies up to date

**Workstations**:
- ✅ Secure .npmrc
- ✅ No malicious hooks
- ✅ MCP configs audited
- ✅ 2FA enabled

### Reporting

Generate compliance reports:
```bash
./compliance/generate-report.sh > report-$(date +%Y%m%d).html
```

## Training

### Required Training

**All Developers** (2 hours):
- Supply chain threats overview
- Secure development practices
- Using security tools
- Incident reporting

**Security Team** (8 hours):
- Threat detection and analysis
- Incident response procedures
- Tool administration
- Policy enforcement

### Training Materials

- [Presentation Slides](docs/training/slides.pdf)
- [Hands-On Labs](docs/training/labs/)
- [Video Recordings](https://internal.company.com/training)
- [Quiz](docs/training/quiz.md)

## Troubleshooting

### Common Issues

**Lambda not triggering**:
- Check EventBridge rule
- Verify GitHub webhook
- Review CloudWatch logs

**False positives**:
- Add to exceptions list
- Update detection logic
- Document justification

**High costs**:
- Reduce log retention
- Optimize Lambda memory
- Implement S3 lifecycle

See [RUNBOOK.md](docs/RUNBOOK.md) for detailed troubleshooting.

## Support

### Internal
- Slack: #security-supply-chain
- Email: security@company.com
- On-Call: PagerDuty

### External
- npm Security: security@npmjs.com
- GitHub Security: https://hackerone.com/github
- AWS Support: AWS Console

## Contributing

### Making Changes

1. Create feature branch
2. Make changes
3. Test thoroughly
4. Submit PR with security review
5. Deploy to staging
6. Deploy to production

### Updating Threat Intelligence

```bash
# Add new malicious package
vim terraform/variables.tf
# Add to malicious_packages list

terraform plan
terraform apply
```

## License

Internal use only - Proprietary

## Acknowledgments

Based on analysis of:
- SANDWORM_MODE campaign (Socket Security)
- Shai-Hulud worm variants
- Industry best practices
- OWASP guidelines

## Additional Resources

- [Implementation Plan](ENTERPRISE_IMPLEMENTATION.md) - 8-week rollout plan
- [Defense Strategy](SECURITY_DEFENSE_PLAN.md) - Comprehensive defense layers
- [Operations Runbook](docs/RUNBOOK.md) - Day-to-day operations
- [Security Policies](docs/POLICIES.md) - Formal policies
- [Training Guide](docs/TRAINING.md) - Training materials

---

**Questions?** Contact security@company.com or #security-supply-chain on Slack
