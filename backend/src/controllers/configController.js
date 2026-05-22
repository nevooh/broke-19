const { getConfig, setConfig } = require('../config/appConfig');

async function getAll(req, res) {
  try {
    const config = await getConfig();
    res.json(config);
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
}

async function update(req, res) {
  try {
    const { key, value } = req.body;
    await setConfig(key, value);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
}

module.exports = { getAll, update };