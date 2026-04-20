resource "aws_api_gateway_rest_api" "url_shortener" {
  name = "url-shortener-api"
}

# --- POST /shorten ---

resource "aws_api_gateway_resource" "shorten" {
  rest_api_id = aws_api_gateway_rest_api.url_shortener.id
  parent_id   = aws_api_gateway_rest_api.url_shortener.root_resource_id
  path_part   = "shorten"
}

resource "aws_api_gateway_method" "shorten_post" {
  rest_api_id   = aws_api_gateway_rest_api.url_shortener.id
  resource_id   = aws_api_gateway_resource.shorten.id
  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "shorten_integration" {
  rest_api_id             = aws_api_gateway_rest_api.url_shortener.id
  resource_id             = aws_api_gateway_resource.shorten.id
  http_method             = aws_api_gateway_method.shorten_post.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY" # Passes raw event to Lambda
  uri                     = aws_lambda_function.shorten.invoke_arn
}

# --- GET /{code} ---

resource "aws_api_gateway_resource" "redirect" {
  rest_api_id = aws_api_gateway_rest_api.url_shortener.id
  parent_id   = aws_api_gateway_rest_api.url_shortener.root_resource_id
  path_part   = "{code}" # Path parameter
}

resource "aws_api_gateway_method" "redirect_get" {
  rest_api_id   = aws_api_gateway_rest_api.url_shortener.id
  resource_id   = aws_api_gateway_resource.redirect.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "redirect_integration" {
  rest_api_id             = aws_api_gateway_rest_api.url_shortener.id
  resource_id             = aws_api_gateway_resource.redirect.id
  http_method             = aws_api_gateway_method.redirect_get.http_method
  integration_http_method = "POST" # Lambda integrations always use POST internally
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.redirect.invoke_arn
}

# Deploy the API (creates a "stage")
resource "aws_api_gateway_deployment" "deployment" {
  rest_api_id = aws_api_gateway_rest_api.url_shortener.id

  # Redeploy whenever routes change
  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_integration.shorten_integration,
      aws_api_gateway_integration.redirect_integration,
    ]))
  }

  depends_on = [
    aws_api_gateway_integration.shorten_integration,
    aws_api_gateway_integration.redirect_integration,
  ]

  # ✅ Create new deployment BEFORE destroying the old one
  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "stage" {
  deployment_id = aws_api_gateway_deployment.deployment.id
  rest_api_id   = aws_api_gateway_rest_api.url_shortener.id
  stage_name    = "dev"

  # ✅ Ensure stage updates before old deployment is deleted
  depends_on = [aws_api_gateway_deployment.deployment]
}

# Allow API Gateway to invoke each Lambda
resource "aws_lambda_permission" "allow_apigw_shorten" {
  statement_id  = "AllowAPIGatewayShorten"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.shorten.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.url_shortener.execution_arn}/*/*"
}

resource "aws_lambda_permission" "allow_apigw_redirect" {
  statement_id  = "AllowAPIGatewayRedirect"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.redirect.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.url_shortener.execution_arn}/*/*"
}