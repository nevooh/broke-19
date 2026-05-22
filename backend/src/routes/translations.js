const router = require('express').Router();
const pool = require('../config/db');

router.get('/:language', async (req, res) => {
  try {
    const { language } = req.params;
    const { rows } = await pool.query(
      'SELECT key, value FROM translations WHERE language = $1',
      [language]
    );
    const translations = rows.reduce((acc, row) => ({
      ...acc,
      [row.key]: row.value
    }), {});
    res.json(translations);
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
});

module.exports = router;