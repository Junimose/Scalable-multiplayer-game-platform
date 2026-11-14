require('dotenv').config();
const express = require('express');
const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, PutCommand } = require('@aws-sdk/lib-dynamodb');

const app = express();
app.use(express.json());

const client = new DynamoDBClient({ region: process.env.AWS_REGION });
const docClient = DynamoDBDocumentClient.from(client);
const TABLE = process.env.DYNAMODB_TABLE;

app.get('/health', (req, res) => res.json({ status: 'ok', service: 'auth' }));
app.get('/', (req, res) => res.json({ message: 'auth service with DynamoDB' }));

app.post('/register', async (req, res) => {
  try {
    const { userId, email } = req.body;
    if (!userId || !email) {
      return res.status(400).json({ error: 'userId and email are required' });
    }
    await docClient.send(new PutCommand({ TableName: TABLE, Item: { userId, email } }));
    res.json({ success: true });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

app.listen(process.env.PORT || 8080, () => console.log('auth running'));