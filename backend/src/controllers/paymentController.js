const IntaSend = require('intasend-node');
const pool = require('../config/db');
const { getConfig } = require('../config/appConfig');
const ws = require('../services/websocket');

const intasend = new IntaSend(
  process.env.INTASEND_PUBLISHABLE_KEY,
  process.env.INTASEND_SECRET_KEY,
  process.env.NODE_ENV === 'production'
);

async function initializePayment(req, res) {
  try {
    const config = await getConfig();
    const { name, email, amount, currency = 'USD', language = 'en', message, gifted_to } = req.body;

    const min = parseFloat(config.donation_min || '0.50');
    if (!amount || parseFloat(amount) < min) {
      return res.status(400).json({ error: `Minimum donation is $${min}` });
    }

    const amountFloat = parseFloat(amount);
    const collection = intasend.collection();

    const response = await collection.charge({
      first_name: name.split(' ')[0],
      last_name: name.split(' ').slice(1).join(' ') || 'Donor',
      email: email,
      host: process.env.APP_URL || 'http://localhost:3000',
      amount: amountFloat,
      currency: currency,
      api_ref: `donation_${Date.now()}`,
      redirect_url: `${process.env.APP_URL || 'http://localhost:3000'}/api/payments/confirm`,
      card_tarrif: 'CUSTOMER-PAYS',
      mobile_tarrif: 'CUSTOMER-PAYS',
    });

    console.log('IntaSend response:', JSON.stringify(response));

    // Save pending donor
    const { rows } = await pool.query(
      `INSERT INTO donors (name, amount, message, language, card_tier, gifted_to, payment_ref, payment_method)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING *`,
      [
        name,
        amountFloat,
        message || '',
        language || 'en',
        getTier(amountFloat),
        gifted_to || null,
        response.id,
        'intasend'
      ]
    );

    res.json({
      payment_url: response.url,
      invoice_id: response.id,
      donor: rows[0],
      amount: amountFloat,
    });
  } catch (err) {
    console.error('Payment error:', err.message);
    res.status(500).json({ error: err.message || 'Payment initialization failed' });
  }
}

function getTier(amount) {
  if (amount <= 0.99) return 'seed';
  if (amount <= 4.99) return 'dollar';
  if (amount <= 9.99) return 'five_star';
  if (amount <= 49.99) return 'ten_club';
  if (amount <= 99.99) return 'big_believer';
  return 'legend';
}

async function confirmPayment(req, res) {
  try {
    const { invoice_id, state } = req.query;
    if (state === 'COMPLETE') {
      res.json({ status: 'success', invoice_id });
    } else {
      res.json({ status: 'failed', invoice_id });
    }
  } catch (err) {
    res.status(500).json({ error: 'Confirmation failed' });
  }
}

async function webhook(req, res) {
  try {
    const payload = req.body;
    console.log('Webhook received:', JSON.stringify(payload));

    if (payload.state === 'COMPLETE') {
      const invoiceId = payload.invoice_id || payload.id;

      // Update donor payment status
      const { rows } = await pool.query(
        `UPDATE donors SET payment_ref = $1 WHERE payment_ref = $2 RETURNING *`,
        [`CONFIRMED_${invoiceId}`, invoiceId]
      );

      if (rows.length > 0) {
        const donor = rows[0];
        // Broadcast to all connected screens
        ws.broadcast({
          type: 'donation',
          donor_number: donor.donor_number,
          name: donor.name,
          amount: donor.amount,
          card_tier: donor.card_tier,
          invoice_id: invoiceId,
        });
        console.log('Donation confirmed and broadcast:', donor.donor_number);
      }
    }

    res.json({ status: 'ok' });
  } catch (err) {
    console.error('Webhook error:', err);
    res.status(500).json({ error: 'Webhook failed' });
  }
}

module.exports = { initializePayment, confirmPayment, webhook };