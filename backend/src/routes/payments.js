const router = require('express').Router();
const { initializePayment, confirmPayment, webhook } = require('../controllers/paymentController');

router.post('/initialize', initializePayment);
router.get('/confirm', confirmPayment);
router.post('/webhook', webhook);

module.exports = router;