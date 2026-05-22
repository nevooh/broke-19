const pool = require('./db');

let cache = {}, lastFetched = null;

async function getConfig() {
  const now = Date.now();
  if (lastFetched && now - lastFetched < 30000) return cache;
  const { rows } = await pool.query('SELECT key, value FROM config');
  cache = rows.reduce((acc, row) => ({ ...acc, [row.key]: row.value }), {});
  lastFetched = now;
  return cache;
}

async function setConfig(key, value) {
  await pool.query(
    'INSERT INTO config (key, value) VALUES ($1, $2) ON CONFLICT (key) DO UPDATE SET value = $2, updated_at = NOW()',
    [key, value]
  );
  lastFetched = null;
}

module.exports = { getConfig, setConfig };