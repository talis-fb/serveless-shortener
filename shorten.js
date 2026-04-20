const { DynamoDBClient, PutItemCommand } = require("@aws-sdk/client-dynamodb");

const client = new DynamoDBClient({
  region: "us-east-1",
  // endpoint: "http://localhost.localstack.cloud:4566", // LocalStack endpoint
  endpoint: "http://localstack-main:4566", // ✅ resolves to your host machine from inside Docker
});

exports.handler = async (event) => {
  try {

  const body = JSON.parse(event.body || "{}");
  const originalUrl = body.url;

  if (!originalUrl) {
    return { statusCode: 400, body: JSON.stringify({ error: "Missing 'url' field" }) };
  }

  // Generate a random 6-char code
  const code = Math.random().toString(36).slice(2, 8);

  console.log(`Setting on dynamo: ${JSON.stringify({ code, originalUrl })}`)

  await client.send(new PutItemCommand({
    TableName: "url_shortener",
    Item: {
      code:        { S: code },
      originalUrl: { S: originalUrl },
    },
  }));

  return {
    statusCode: 200,
    body: JSON.stringify({ shortUrl: `http://localhost:4566/restapis/.../short/${code}` }),
  };
  } catch(err) {
    console.log(err);
    return {
    statusCode: 500,
    body: 'Internal Server error'
  };
  }

};