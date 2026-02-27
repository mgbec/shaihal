const { S3Client, PutObjectCommand } = require('@aws-sdk/client-s3');
const { SNSClient, PublishCommand } = require('@aws-sdk/client-sns');
const { SecretsManagerClient, GetSecretValueCommand } = require('@aws-sdk/client-secrets-manager');

const s3 = new S3Client();
const sns = new SNSClient();
const secrets = new SecretsManagerClient();

const MALICIOUS_PACKAGES = JSON.parse(process.env.MALICIOUS_PACKAGES || '[]');
const SNS_TOPIC_ARN = process.env.SNS_TOPIC_ARN;
const S3_BUCKET = process.env.S3_BUCKET;

// Common typosquatting patterns
const TYPOSQUAT_PATTERNS = {
  'supports-color': ['suport-color', 'support-color', 'supports-colour'],
  'rimraf': ['rimarf', 'rimraff'],
  'lodash': ['lodsh', 'lodas', 'loadash'],
  'express': ['expres', 'expresss', 'xpress'],
  'react': ['raect', 'recat', 'reactt'],
  'axios': ['axois', 'axioss', 'axio']
};

exports.handler = async (event) => {
  console.log('Event:', JSON.stringify(event, null, 2));
  
  try {
    // Handle GitHub webhook
    if (event.headers && event.headers['x-github-event']) {
      return await handleGitHubWebhook(event);
    }
    
    // Handle scheduled scan
    if (event.source === 'aws.events') {
      return await handleScheduledScan(event);
    }
    
    return {
      statusCode: 400,
      body: JSON.stringify({ error: 'Unknown event type' })
    };
  } catch (error) {
    console.error('Error:', error);
    await sendAlert('ERROR', `Scanner error: ${error.message}`);
    
    return {
      statusCode: 500,
      body: JSON.stringify({ error: error.message })
    };
  }
};


async function handleGitHubWebhook(event) {
  const githubEvent = event.headers['x-github-event'];
  const payload = JSON.parse(event.body);
  
  console.log(`GitHub event: ${githubEvent}`);
  
  // Handle pull request events
  if (githubEvent === 'pull_request') {
    const action = payload.action;
    const pr = payload.pull_request;
    
    if (action === 'opened' || action === 'synchronize') {
      const results = await scanPullRequest(payload);
      await logScanResults(results);
      
      if (results.threats.length > 0) {
        await sendAlert('CRITICAL', `Threats detected in PR #${pr.number}: ${results.threats.join(', ')}`);
        await commentOnPR(payload, results);
      }
      
      return {
        statusCode: 200,
        body: JSON.stringify({ scanned: true, threats: results.threats.length })
      };
    }
  }
  
  // Handle push events
  if (githubEvent === 'push') {
    const results = await scanRepository(payload.repository);
    await logScanResults(results);
    
    if (results.threats.length > 0) {
      await sendAlert('HIGH', `Threats detected in ${payload.repository.full_name}`);
    }
  }
  
  return {
    statusCode: 200,
    body: JSON.stringify({ message: 'Webhook processed' })
  };
}

async function scanPullRequest(payload) {
  const repo = payload.repository;
  const pr = payload.pull_request;
  
  console.log(`Scanning PR #${pr.number} in ${repo.full_name}`);
  
  const results = {
    repository: repo.full_name,
    pr_number: pr.number,
    threats: [],
    warnings: [],
    timestamp: new Date().toISOString()
  };
  
  try {
    // Get changed files
    const githubToken = await getGitHubToken();
    const files = await getChangedFiles(repo.full_name, pr.number, githubToken);
    
    // Check for dependency file changes
    const depFiles = files.filter(f => 
      f.filename === 'package.json' || 
      f.filename === 'package-lock.json' ||
      f.filename.endsWith('.github/workflows/*.yml')
    );
    
    for (const file of depFiles) {
      if (file.filename === 'package.json') {
        const content = await getFileContent(repo.full_name, file.filename, pr.head.sha, githubToken);
        const packageJson = JSON.parse(content);
        
        // Check dependencies
        const allDeps = {
          ...packageJson.dependencies,
          ...packageJson.devDependencies
        };
        
        for (const [pkg, version] of Object.entries(allDeps)) {
          // Check against malicious packages
          if (MALICIOUS_PACKAGES.includes(pkg)) {
            results.threats.push(`MALICIOUS PACKAGE: ${pkg}`);
          }
          
          // Check for typosquatting
          for (const [correct, typos] of Object.entries(TYPOSQUAT_PATTERNS)) {
            if (typos.includes(pkg)) {
              results.threats.push(`TYPOSQUAT: ${pkg} (should be ${correct}?)`);
            }
          }
        }
      }
      
      // Check workflow files for dangerous patterns
      if (file.filename.includes('.github/workflows/')) {
        const content = await getFileContent(repo.full_name, file.filename, pr.head.sha, githubToken);
        
        if (content.includes('pull_request_target')) {
          results.warnings.push(`Workflow uses pull_request_target: ${file.filename}`);
        }
        
        if (content.includes('toJSON(secrets)')) {
          results.threats.push(`CRITICAL: Workflow serializes secrets in ${file.filename}`);
        }
      }
    }
  } catch (error) {
    console.error('Scan error:', error);
    results.warnings.push(`Scan error: ${error.message}`);
  }
  
  return results;
}

async function getGitHubToken() {
  const command = new GetSecretValueCommand({
    SecretId: process.env.GITHUB_SECRET_ARN
  });
  const response = await secrets.send(command);
  return response.SecretString;
}

async function getChangedFiles(repo, prNumber, token) {
  const response = await fetch(
    `https://api.github.com/repos/${repo}/pulls/${prNumber}/files`,
    {
      headers: {
        'Authorization': `Bearer ${token}`,
        'Accept': 'application/vnd.github.v3+json'
      }
    }
  );
  return await response.json();
}

async function getFileContent(repo, path, ref, token) {
  const response = await fetch(
    `https://api.github.com/repos/${repo}/contents/${path}?ref=${ref}`,
    {
      headers: {
        'Authorization': `Bearer ${token}`,
        'Accept': 'application/vnd.github.v3.raw'
      }
    }
  );
  return await response.text();
}

async function commentOnPR(payload, results) {
  const githubToken = await getGitHubToken();
  const repo = payload.repository.full_name;
  const prNumber = payload.pull_request.number;
  
  let comment = '## 🚨 Security Scan Results\n\n';
  
  if (results.threats.length > 0) {
    comment += '### Critical Threats Detected\n\n';
    results.threats.forEach(threat => {
      comment += `- ❌ ${threat}\n`;
    });
    comment += '\n**Action Required**: These issues must be resolved before merging.\n\n';
  }
  
  if (results.warnings.length > 0) {
    comment += '### Warnings\n\n';
    results.warnings.forEach(warning => {
      comment += `- ⚠️ ${warning}\n`;
    });
  }
  
  await fetch(
    `https://api.github.com/repos/${repo}/issues/${prNumber}/comments`,
    {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${githubToken}`,
        'Accept': 'application/vnd.github.v3+json',
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ body: comment })
    }
  );
}

async function logScanResults(results) {
  const key = `scans/${new Date().toISOString().split('T')[0]}/${Date.now()}.json`;
  
  await s3.send(new PutObjectCommand({
    Bucket: S3_BUCKET,
    Key: key,
    Body: JSON.stringify(results, null, 2),
    ContentType: 'application/json'
  }));
}

async function sendAlert(severity, message) {
  await sns.send(new PublishCommand({
    TopicArn: SNS_TOPIC_ARN,
    Subject: `[${severity}] Supply Chain Security Alert`,
    Message: message
  }));
}

async function handleScheduledScan(event) {
  console.log('Running scheduled scan');
  // Implement organization-wide scan logic
  return { statusCode: 200, body: 'Scheduled scan completed' };
}

async function scanRepository(repo) {
  // Implement full repository scan
  return {
    repository: repo.full_name,
    threats: [],
    warnings: [],
    timestamp: new Date().toISOString()
  };
}
