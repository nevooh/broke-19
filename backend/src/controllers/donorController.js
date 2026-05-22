const pool = require('../config/db');
const { getConfig } = require('../config/appConfig');
const ws = require('../services/websocket');

function getTier(amount, config) {
  if (amount <= parseFloat(config.tier_seed_max)) return 'seed';
  if (amount <= parseFloat(config.tier_dollar_max)) return 'dollar';
  if (amount <= parseFloat(config.tier_five_max)) return 'five_star';
  if (amount <= parseFloat(config.tier_ten_max)) return 'ten_club';
  if (amount <= parseFloat(config.tier_legend_max)) return 'big_believer';
  return 'legend';
}

async function createDonor(req, res) {
  try {
    const config = await getConfig();
    const { name, amount, message, language, gifted_to, payment_ref, payment_method } = req.body;
    const min = parseFloat(config.donation_min || '0.01');
    if (!name || !amount || parseFloat(amount) < min) {
      return res.status(400).json({ error: `Minimum donation is $${min}` });
    }
    const tier = getTier(parseFloat(amount), config);
    const { rows } = await pool.query(
      `INSERT INTO donors (name, amount, message, language, card_tier, gifted_to, payment_ref, payment_method)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING *`,
      [name, amount, message, language || 'en', tier, gifted_to, payment_ref, payment_method]
    );
    ws.broadcast({
      type: 'donation',
      donor_number: rows[0].donor_number,
      name: rows[0].name,
      amount: rows[0].amount,
      card_tier: rows[0].card_tier,
    });
    res.status(201).json({ donor: rows[0] });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Server error' });
  }
}

async function getDashboard(req, res) {
  try {
    const config = await getConfig();
    const totals = await pool.query(
      'SELECT COUNT(*) as donor_count, COALESCE(SUM(amount), 0) as total_raised FROM donors'
    );
    const recent = await pool.query(
      'SELECT donor_number, name, amount, card_tier, message, created_at FROM donors ORDER BY created_at DESC LIMIT 20'
    );
    const total_raised = parseFloat(totals.rows[0].total_raised);
    const donor_count = parseInt(totals.rows[0].donor_count);
    res.json({
      config: {
        ...config,
        total_raised,
        total_donors: donor_count,
      },
      total_raised,
      donor_count,
      vault_target: parseFloat(config.vault_target),
      recent_donors: recent.rows
    });
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
}

async function transferCard(req, res) {
  try {
    const { donor_id, gifted_to } = req.body;
    const { rows } = await pool.query(
      'UPDATE donors SET gifted_to = $1 WHERE id = $2 RETURNING *',
      [gifted_to, donor_id]
    );
    if (!rows.length) return res.status(404).json({ error: 'Donor not found' });
    res.json({ donor: rows[0] });
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
}
async function getHallOfFame(req, res) {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = 50;
    const offset = (page - 1) * limit;
    const search = req.query.search || '';

    let query, params;

    if (search) {
      query = `
        SELECT donor_number, name, amount, card_tier, message, created_at, gifted_to
        FROM donors
        WHERE name ILIKE $1 OR donor_number::text ILIKE $1
        ORDER BY donor_number ASC
        LIMIT $2 OFFSET $3
      `;
      params = [`%${search}%`, limit, offset];
    } else {
      query = `
        SELECT donor_number, name, amount, card_tier, message, created_at, gifted_to
        FROM donors
        ORDER BY donor_number ASC
        LIMIT $1 OFFSET $2
      `;
      params = [limit, offset];
    }

    const { rows } = await pool.query(query, params);
    const total = await pool.query(
      search
        ? `SELECT COUNT(*) FROM donors WHERE name ILIKE $1 OR donor_number::text ILIKE $1`
        : `SELECT COUNT(*) FROM donors`,
      search ? [`%${search}%`] : []
    );

    res.json({
      donors: rows,
      page,
      total: parseInt(total.rows[0].count),
      has_more: offset + limit < parseInt(total.rows[0].count),
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Server error' });
  }
}

async function getLeaderboard(req, res) {
  try {
    const byAmount = await pool.query(`
      SELECT donor_number, name, amount, card_tier
      FROM donors
      ORDER BY amount DESC
      LIMIT 20
    `);

    const byNumber = await pool.query(`
      SELECT donor_number, name, amount, card_tier
      FROM donors
      ORDER BY donor_number ASC
      LIMIT 20
    `);

    res.json({
      top_by_amount: byAmount.rows,
      top_by_number: byNumber.rows,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Server error' });
  }
}
module.exports = { createDonor, getDashboard, transferCard, getHallOfFame, getLeaderboard };