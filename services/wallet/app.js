require('dotenv').config();
const express = require('express');
const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, GetCommand } = require('@aws-sdk/lib-dynamodb');

const app = express();
app.use(express.json());

const client = new DynamoDBClient({ region: process.env.AWS_REGION });
const docClient = DynamoDBDocumentClient.from(client);
const TABLE = process.env.DYNAMODB_TABLE;

app.get(['/health', '/wallet/health'], (req, res) => res.json({ status: 'ok', service: 'wallet' }));

app.get(['/:userId', '/wallet/:userId'], async (req, res) => {
  try {
    const { userId } = req.params;
    const data = await docClient.send(new GetCommand({
      TableName: TABLE,
      Key: { userId }
    }));
    res.json(data.Item || { userId, balance: 0 });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

app.listen(process.env.PORT || 8080, () => console.log('wallet running'));