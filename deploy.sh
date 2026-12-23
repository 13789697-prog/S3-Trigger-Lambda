#!/usr/bin/env bash
set -euo pipefail
BUCKET="${1:?bucket name required}"
FUNCTION="${2:-s3-upload-logger}"
ROLE_ARN="${3:?lambda execution role ARN required}"
REGION="${4:-eu-central-1}"

zip function.zip lambda_function.py
aws lambda create-function \
  --function-name "$FUNCTION" \
  --runtime python3.12 \
  --handler lambda_function.lambda_handler \
  --role "$ROLE_ARN" \
  --zip-file fileb://function.zip \
  --region "$REGION"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
aws lambda add-permission \
  --function-name "$FUNCTION" \
  --statement-id s3invoke \
  --action lambda:InvokeFunction \
  --principal s3.amazonaws.com \
  --source-arn "arn:aws:s3:::$BUCKET" \
  --source-account "$ACCOUNT_ID" \
  --region "$REGION"

aws s3api put-bucket-notification-configuration \
  --bucket "$BUCKET" \
  --notification-configuration "{\"LambdaFunctionConfigurations\":[{\"LambdaFunctionArn\":\"arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:${FUNCTION}\",\"Events\":[\"s3:ObjectCreated:*\" ]}]}" \
  --region "$REGION"
