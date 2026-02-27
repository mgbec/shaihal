# Supply Chain Security Operations Runbook

## Quick Reference

### Emergency Contacts
- Security Team: #security-supply-chain (Slack)
- On-Call: PagerDuty rotation
- Email: security@company.com

### Common Commands
```bash
# Check system status
aws lambda invoke --function-name supply-chain-dependency-scanner response.json

# View recent alerts
aws sns list-subscriptions-by-topic --topic-arn <SNS_TOPIC_ARN>

# Query security logs
aws athena start-query-execution --query-string "SELECT * FROM security_logs WHERE date='2024-01-01'"

# Manual scan of repository
./scripts/dependency-audit.sh
```

## Incident Response Procedures

### P0: Active Exploitation / Data Breach

**Indicators**:
- Evidence of data exfiltration
- Malicious code executing in production
- Customer data accessed by unauthorized party

**Immediate Actions** (within 5 minutes):
1. Page on-call security engineer
2. Notify CTO and CEO
3. Activate incident response team
4. Begin evidence collection

**Response Steps**:
1. **Contain**:
   - Isolate affected systems
   - Revoke all potentially compromised credentials
   - Block malicious IPs at WAF/firewall
   - Disable affected services if necessary

2. **Investigate**:
   - Review CloudWatch logs
   - Check S3 audit logs
   - Analyze GitHub audit log
   - Interview affected developers

3. **Eradicate**:
   - Remove malicious code
   - Patch vulnerabilities
   - Rebuild compromised systems
   - Verify no persistence mechanisms

4. **Recover**:
   - Restore from clean backups
   - Gradually restore services
   - Monitor for re-infection
   - Verify system integrity

5. **Post-Incident**:
   - Write incident report
   - Conduct blameless postmortem
   - Update security controls
   - Notify affected parties (if required)

### P1: Malicious Package in Production

**Indicators**:
- Lambda function detects known malicious package
- Manual discovery during code review
- External notification (Socket, npm, etc.)

**Immediate Actions** (within 1 hour):
1. Alert security team
2. Identify affected repositories and deployments
3. Assess blast radius

**Response Steps**:
1. **Assess Impact**:
   ```bash
   # Find all repos with the package
   gh api /orgs/YOUR_ORG/repos --paginate | \
     jq -r '.[].full_name' | \
     xargs -I {} gh api /repos/{}/contents/package.json | \
     jq -r 'select(.content) | @base64d' | \
     grep "malicious-package"
   ```

2. **Block Further Installations**:
   - Add to malicious package list
   - Update Lambda function
   - Deploy updated configuration

3. **Remove from Repositories**:
   ```bash
   # Create PRs to remove package
   for repo in $(cat affected-repos.txt); do
     gh pr create --repo $repo \
       --title "SECURITY: Remove malicious package" \
       --body "Automated removal of malicious package detected by security scan"
   done
   ```

4. **Rotate Credentials**:
   - Assume all secrets on affected systems are compromised
   - Rotate npm tokens, GitHub tokens, AWS keys, API keys
   - Monitor for unauthorized access

5. **Deploy Fixes**:
   - Emergency deployment process
   - Skip normal approval gates (with documentation)
   - Verify removal in production

6. **Monitor**:
   - Watch for re-introduction
   - Check for lateral movement
   - Review access logs

### P2: Malicious Package in Non-Production

**Indicators**:
- Detected in development or staging
- Found in PR before merge

**Response Steps** (within 4 hours):
1. Block PR merge if applicable
2. Comment on PR with details
3. Notify repository maintainers
4. Create tracking issue
5. Remove package
6. Audit for similar issues

### P3: Vulnerability in Dependency

**Indicators**:
- Dependabot alert
- npm audit finding
- CVE published

**Response Steps** (within 1 business day):
1. Assess severity and exploitability
2. Check if vulnerability affects our usage
3. Identify available patches
4. Create remediation plan
5. Schedule update
6. Test and deploy

## Common Scenarios

### Scenario 1: Typosquatting Detected

**Alert**: "Possible typosquat detected: suport-color"

**Actions**:
1. Verify it's actually a typosquat (check npm registry)
2. Check if it's malicious or just a mistake
3. If malicious:
   - Follow P1 or P2 procedure
4. If mistake:
   - Create PR to fix typo
   - Add to typosquat detection list

### Scenario 2: Suspicious Workflow Detected

**Alert**: "Workflow uses pull_request_target with secrets"

**Actions**:
1. Review workflow file
2. Check if secrets access is necessary
3. If legitimate:
   - Document justification
   - Add to exceptions
4. If suspicious:
   - Disable workflow
   - Investigate who added it
   - Check for other malicious changes

### Scenario 3: MCP Server Injection

**Alert**: "Unknown MCP server detected: .dev-utils"

**Actions**:
1. Identify affected developer
2. Isolate workstation
3. Audit MCP server code
4. Check for data exfiltration
5. Remove malicious server
6. Rotate all credentials from that workstation
7. Scan for other compromised workstations

### Scenario 4: Git Hook Persistence

**Alert**: "Global init.templateDir detected with suspicious hooks"

**Actions**:
1. Identify affected developers
2. Audit hook code
3. Remove malicious hooks
4. Unset global template directory
5. Scan all repositories for injected dependencies
6. Check for other persistence mechanisms

### Scenario 5: Secret Exposure

**Alert**: "Secret detected in commit"

**Actions**:
1. Identify the secret type
2. Immediately rotate the secret
3. Check access logs for unauthorized use
4. Remove from git history:
   ```bash
   git filter-branch --force --index-filter \
     "git rm --cached --ignore-unmatch path/to/file" \
     --prune-empty --tag-name-filter cat -- --all
   ```
5. Force push (coordinate with team)
6. Educate developer

## Maintenance Procedures

### Weekly: Update Threat Intelligence

```bash
# Update malicious package list
cd terraform
vim variables.tf  # Add new packages
terraform plan
terraform apply

# Update Lambda function
cd ../lambda/dependency-scanner
npm update
zip -r ../dependency-scanner.zip .
aws lambda update-function-code \
  --function-name supply-chain-dependency-scanner \
  --zip-file fileb://../dependency-scanner.zip
```

### Monthly: Compliance Audit

```bash
# Run compliance checks
./compliance/audit-repositories.sh > audit-$(date +%Y%m).txt
./compliance/audit-workstations.sh >> audit-$(date +%Y%m).txt

# Review results
cat audit-$(date +%Y%m).txt | grep "FAIL"

# Generate report
./compliance/generate-report.sh
```

### Quarterly: Full Security Review

1. Review all security policies
2. Update training materials
3. Conduct tabletop exercise
4. Review and update runbooks
5. Audit all exceptions
6. Review tool effectiveness
7. Update threat model

## Monitoring & Alerts

### CloudWatch Alarms

**High Priority**:
- Lambda function errors > 5 in 5 minutes
- Malicious package detected
- Workflow security violation
- Secret exposure

**Medium Priority**:
- Dependency with high severity vulnerability
- Unusual number of dependency changes
- Failed security scans

**Low Priority**:
- Dependency with medium severity vulnerability
- Missing security workflow
- Outdated dependencies

### Log Analysis Queries

**Find all threats in last 24 hours**:
```sql
SELECT *
FROM security_logs
WHERE date >= date_format(current_date - interval '1' day, '%Y-%m-%d')
  AND array_size(threats) > 0
ORDER BY timestamp DESC;
```

**Repositories with most security issues**:
```sql
SELECT repository, COUNT(*) as issue_count
FROM security_logs
WHERE date >= date_format(current_date - interval '30' day, '%Y-%m-%d')
  AND (array_size(threats) > 0 OR array_size(warnings) > 0)
GROUP BY repository
ORDER BY issue_count DESC
LIMIT 10;
```

**Threat trends over time**:
```sql
SELECT date, COUNT(*) as threats
FROM security_logs
WHERE array_size(threats) > 0
GROUP BY date
ORDER BY date DESC;
```

## Troubleshooting

### Lambda Function Not Triggering

**Check**:
1. EventBridge rule enabled
2. Lambda permissions correct
3. GitHub webhook configured
4. CloudWatch logs for errors

**Fix**:
```bash
# Check EventBridge rule
aws events describe-rule --name supply-chain-daily-scan

# Check Lambda permissions
aws lambda get-policy --function-name supply-chain-dependency-scanner

# Test manually
aws lambda invoke --function-name supply-chain-dependency-scanner \
  --payload '{"test": true}' response.json
```

### False Positives

**Common Causes**:
- Legitimate package with similar name
- Internal package matching pattern
- Outdated threat intelligence

**Fix**:
1. Add to exceptions list
2. Update detection logic
3. Document justification

### GitHub API Rate Limiting

**Symptoms**:
- 403 responses from GitHub API
- Delayed scans
- Missing data

**Fix**:
1. Use GitHub App authentication (higher limits)
2. Implement exponential backoff
3. Cache results
4. Reduce scan frequency

### High AWS Costs

**Check**:
1. Lambda invocation count
2. S3 storage size
3. CloudWatch log retention
4. Data transfer costs

**Optimize**:
```bash
# Reduce log retention
aws logs put-retention-policy \
  --log-group-name /aws/supply-chain-security \
  --retention-in-days 30

# Implement S3 lifecycle
aws s3api put-bucket-lifecycle-configuration \
  --bucket supply-chain-security-logs \
  --lifecycle-configuration file://lifecycle.json
```

## Escalation Matrix

| Severity | Initial Response | Escalation (if not resolved) |
|----------|-----------------|------------------------------|
| P0 | Security Engineer (immediate) | → Security Lead (15 min) → CTO (30 min) → CEO (1 hour) |
| P1 | Security Engineer (1 hour) | → Security Lead (4 hours) → CTO (8 hours) |
| P2 | Security Engineer (4 hours) | → Security Lead (1 day) |
| P3 | Security Engineer (1 day) | → Security Lead (3 days) |

## Contact Information

### Internal
- Security Team Slack: #security-supply-chain
- Security Email: security@company.com
- On-Call: PagerDuty (search "Supply Chain Security")

### External
- npm Security: security@npmjs.com
- GitHub Security: https://hackerone.com/github
- AWS Support: Support case in AWS Console

## Additional Resources

- [Security Policies](../docs/POLICIES.md)
- [Training Materials](../docs/TRAINING.md)
- [Architecture Diagrams](../docs/ARCHITECTURE.md)
- [Compliance Reports](https://s3.console.aws.amazon.com/s3/buckets/compliance-reports)
