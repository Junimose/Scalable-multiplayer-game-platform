require('dotenv').config();
const express = require('express');

const app = express();
app.use(express.json());

app.get(['/health', '/game/health'], (req, res) => res.json({ status: 'ok', service: 'game' }));
app.get(['/', '/game', '/game/'], (req, res) => res.json({ message: 'game service with DynamoDB - game logic here' }));

app.post(['/play', '/game/play'], (req, res) => {
  try {
    const { userId, bet } = req.body;
    if (!userId || typeof bet !== 'number' || bet <= 0) {
      return res.status(400).json({ error: 'Valid userId and a positive bet amount are required' });
    }
    const win = Math.random() > 0.5;
    res.json({ userId, bet, win, payout: win ? bet * 2 : 0 });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

app.listen(process.env.PORT || 8080, () => console.log('game running'));