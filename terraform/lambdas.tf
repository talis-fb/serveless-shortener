# IAM Role — required for every Lambda function
resource "aws_iam_role" "lambda_role" {
  name = "lambda-url-shortener-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Allow Lambda to read/write DynamoDB
resource "aws_iam_role_policy" "lambda_dynamo_policy" {
  name = "lambda-dynamo-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["dynamodb:PutItem", "dynamodb:GetItem"]
      Resource = aws_dynamodb_table.url_shortener.arn
    }]
  })
}

# Package the lambda code into zip files
data "archive_file" "shorten_zip" {
  type        = "zip"
  source_file = "${path.module}/../shorten.js"
  output_path = "${path.module}/../shorten.zip"
}

data "archive_file" "redirect_zip" {
  type        = "zip"
  source_file = "${path.module}/../redirect.js"
  output_path = "${path.module}/../redirect.zip"
}

# The POST /shorten function
resource "aws_lambda_function" "shorten" {
  function_name    = "url-shorten"
  role             = aws_iam_role.lambda_role.arn
  handler          = "shorten.handler" # filename.exportedFunction
  runtime          = "nodejs20.x"
  filename         = data.archive_file.shorten_zip.output_path
  source_code_hash = data.archive_file.shorten_zip.output_base64sha256
}

# The GET /{code} function
resource "aws_lambda_function" "redirect" {
  function_name    = "url-redirect"
  role             = aws_iam_role.lambda_role.arn
  handler          = "redirect.handler"
  runtime          = "nodejs20.x"
  filename         = data.archive_file.redirect_zip.output_path
  source_code_hash = data.archive_file.redirect_zip.output_base64sha256
}