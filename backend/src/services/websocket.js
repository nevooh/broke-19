const WebSocket = require('ws');

let wss;

function init(server) {
  wss = new WebSocket.Server({ server });
  wss.on('connection', (ws) => {
    ws.send(JSON.stringify({ type: 'connected', message: 'Live dashboard connected' }));
  });
  console.log('WebSocket server ready');
}

function broadcast(data) {
  if (!wss) return;
  wss.clients.forEach((client) => {
    if (client.readyState === WebSocket.OPEN) {
      client.send(JSON.stringify(data));
    }
  });
}

module.exports = { init, broadcast };