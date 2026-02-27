# Lambda function for dependency scanning

# IAM role for Lambda
resource "aws_iam_role" "dependency_scanner" {
  name = "supply-chain-dependency-scanner"
  
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.dependency_scanner.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "scanner_policy" {
  name = "dependency-scanner-policy"
  role = aws_iam_role.dependency_scanner.id
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject"
        ]
        Resource = "${aws_s3_bucket.security_logs.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.security_alerts.arn
      },
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = aws_secretsmanager_secret.github_token.arn
      }
    ]
  })
}

# Lambda function
resource "aws_lambda_function" "dependency_scanner" {
  filename         = "${path.module}/lambda/dependency-scanner.zip"
  function_name    = "supply-chain-dependency-scanner"
  role            = aws_iam_role.dependency_scanner.arn
  handler         = "index.handler"
  source_code_hash = filebase64sha256("${path.module}/lambda/dependency-scanner.zip")
  runtime         = "nodejs20.x"
  timeout         = 300
  memory_size     = 512
  
  environment {
    variables = {
      MALICIOUS_PACKAGES = jsonencode(var.malicious_packages)
      SNS_TOPIC_ARN     = aws_sns_topic.security_alerts.arn
      S3_BUCKET         = aws_s3_bucket.security_logs.id
      GITHUB_SECRET_ARN = aws_secretsmanager_secret.github_token.arn
    }
  }
}

# Lambda function URL for GitHub webhooks
resource "aws_lambda_function_url" "dependency_scanner" {
  function_name      = aws_lambda_function.dependency_scanner.function_name
  authorization_type = "NONE"
  
  cors {
    allow_origins = ["https://github.com"]
    allow_methods = ["POST"]
    max_age       = 86400
  }
}
