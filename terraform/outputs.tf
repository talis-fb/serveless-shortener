output "api_base_url" {
  value = "http://localhost:4566/restapis/${aws_api_gateway_rest_api.url_shortener.id}/dev/_user_request_"
}