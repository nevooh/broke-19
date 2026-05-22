const express = require('express');
const cors = require('cors');
const http = require('http');
require('dotenv').config();

const donorRoutes = require('./routes/donors');
const configRoutes = require('./routes/config');
const translationRoutes = require('./routes/translations');
const ws = require('./services/websocket');
const paymentRoutes = require('./routes/payments');

const app = express();
const server = http.createServer(app);

app.use(cors());
app.use(express.json());
app.use((req, res, next) => {
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  next();
});

app.use('/api/donors', donorRoutes);
app.use('/api/config', configRoutes);
app.use('/api/translations', translationRoutes);
app.use('/api/payments', paymentRoutes);
app.get('/health', (_, res) => res.json({ status: 'ok' }));

ws.init(server);

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => console.log(`BrokeAt19 running on port ${PORT}`));