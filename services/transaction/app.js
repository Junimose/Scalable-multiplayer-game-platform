require('dotenv').config();
const express = require('express');
const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, PutCommand, QueryCommand } = require('@aws-sdk/lib-dynamodb');

const app = express();
app.use(express.json());

const client = new DynamoDBClient({ region: process.env.AWS_REGION });
const docClient = DynamoDBDocumentClient.from(client);
const TABLE = process.env.DYNAMODB_TABLE;

app.get('/health', (req, res) => res.json({ status: 'ok', service: 'transaction' }));

app.get('/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    
    // Using QueryCommand instead of ScanCommand (requires a GSI on userId, or assumes userId is sort key / primary key). 
    // If your table uses transactionId as the primary partition key, a GSI on userId is recommended.
    const result = await docClient.send(new QueryCommand({
      TableName: TABLE,
      IndexName: 'UserIdIndex', // Replace or remove if userId is the partition key
      KeyConditionExpression: 'userId = :uid',
      ExpressionAttributeValues: { ':uid': userId }
    }));
    
    res.json(result.Items || []);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

app.post('/', async (req, res) => {
  try {
    const { transactionId, userId, amount } = req.body;
    if (!transactionId || !userId || amount === undefined) {
      return res.status(400).json({ error: 'transactionId, userId, and amount are required' });
    }
    
    await docClient.send(new PutCommand({ 
      TableName: TABLE, 
      Item: { transactionId, userId, amount, createdAt: new Date().toISOString() } 
    }));
    
    res.json({ success: true });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

app.listen(process.env.PORT || 8080, () => console.log('transaction running'));