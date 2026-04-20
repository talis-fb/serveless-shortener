const { DynamoDBClient, GetItemCommand } = require("@aws-sdk/client-dynamodb");

const client = new DynamoDBClient({
  region: "us-east-1",
  endpoint: "http://localstack-main:4566",
});

exports.handler = async (event) => {
  const code = event.pathParameters?.code;

  if (!code) {
    return { statusCode: 400, body: JSON.stringify({ error: "Missing code" }) };
  }

  const result = await client.send(new GetItemCommand({
    TableName: "url_shortener",
    Key: { code: { S: code } },
  }));

  if (!result.Item) {
    return { statusCode: 404, body: JSON.stringify({ error: "URL not found" }) };
  }

  return {
    statusCode: 301,
    headers: { Location: result.Item.originalUrl.S },
    body: "",
  };
};