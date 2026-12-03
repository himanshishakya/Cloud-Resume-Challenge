#!/usr/bin/env bash
set -euo pipefail

# Browser-only AWS CloudShell deployment script (100% Free Tier friendly)
REGION="${AWS_REGION:-ap-south-1}"
TABLE_NAME="cloud-resume-visitors"
ROLE_NAME="cloud-resume-lambda-role"
LAMBDA_NAME="cloud-resume-counter"
API_NAME="cloud-resume-api"
BUCKET_NAME="himanshi-cloud-resume-$(date +%s)"

echo "1. Creating DynamoDB table: $TABLE_NAME in $REGION..."
aws dynamodb create-table \
  --table-name "$TABLE_NAME" \
  --attribute-definitions AttributeName=id,AttributeType=S \
  --key-schema AttributeName=id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region "$REGION" >/dev/null 2>&1 || echo "Table already exists, continuing..."

aws dynamodb wait table-exists --table-name "$TABLE_NAME" --region "$REGION"

echo "2. Creating IAM role for Lambda..."
TRUST_POLICY='{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
aws iam create-role \
  --role-name "$ROLE_NAME" \
  --assume-role-policy-document "$TRUST_POLICY" >/dev/null 2>&1 || true

aws iam attach-role-policy \
  --role-name "$ROLE_NAME" \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole || true

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
DDB_POLICY=$(cat <<POLICY
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["dynamodb:UpdateItem","dynamodb:GetItem"],"Resource":"arn:aws:dynamodb:${REGION}:${ACCOUNT_ID}:table/${TABLE_NAME}"}]}
POLICY
)
aws iam put-role-policy \
  --role-name "$ROLE_NAME" \
  --policy-name DynamoDBVisitorCounterPolicy \
  --policy-document "$DDB_POLICY"

echo "Waiting 10s for IAM role propagation..."
sleep 10

echo "3. Packaging and deploying Lambda function..."
zip -j lambda_function.zip backend/lambda_function.py
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

aws lambda create-function \
  --function-name "$LAMBDA_NAME" \
  --runtime python3.12 \
  --role "$ROLE_ARN" \
  --handler lambda_function.lambda_handler \
  --zip-file fileb://lambda_function.zip \
  --environment "Variables={TABLE_NAME=${TABLE_NAME}}" \
  --region "$REGION" >/dev/null 2>&1 || \
aws lambda update-function-code \
  --function-name "$LAMBDA_NAME" \
  --zip-file fileb://lambda_function.zip \
  --region "$REGION" >/dev/null

LAMBDA_ARN=$(aws lambda get-function --function-name "$LAMBDA_NAME" --region "$REGION" --query Configuration.FunctionArn --output text)

echo "4. Creating HTTP API Gateway..."
API_ID=$(aws apigatewayv2 create-api \
  --name "$API_NAME" \
  --protocol-type HTTP \
  --cors-configuration AllowOrigins="*",AllowMethods="GET,POST,OPTIONS",AllowHeaders="Content-Type" \
  --target "$LAMBDA_ARN" \
  --region "$REGION" \
  --query ApiId --output text)

aws lambda add-permission \
  --function-name "$LAMBDA_NAME" \
  --statement-id "apigateway-invoke-$(date +%s)" \
  --action lambda:InvokeFunction \
  --principal apigateway.amazonaws.com \
  --source-arn "arn:aws:execute-api:${REGION}:${ACCOUNT_ID}:${API_ID}/*" \
  --region "$REGION" >/dev/null

API_URL="https://${API_ID}.execute-api.${REGION}.amazonaws.com"
echo "API Gateway URL: $API_URL"

echo "5. Updating frontend/script.js with API URL and uploading to S3..."
sed -i "s|YOUR_API_GATEWAY_INVOKE_URL|${API_URL}|g" frontend/script.js

aws s3 mb "s3://${BUCKET_NAME}" --region "$REGION"
aws s3 sync frontend/ "s3://${BUCKET_NAME}/"

echo "=========================================="
echo "Deployment step 1 complete!"
echo "S3 Bucket: $BUCKET_NAME"
echo "API URL:   $API_URL"
echo "Next: In AWS Console -> CloudFront -> Create Distribution -> Select S3 bucket ($BUCKET_NAME) with Origin Access Control (OAC) and Default Root Object: index.html"
echo "=========================================="
