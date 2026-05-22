const router = require('express').Router();
const { getAll, update } = require('../controllers/configController');

router.get('/', getAll);
router.post('/', update);

module.exports = router;