const router = require('express').Router();
const { 
  createDonor, 
  getDashboard, 
  transferCard,
  getHallOfFame,
  getLeaderboard
} = require('../controllers/donorController');

router.get('/dashboard', getDashboard);
router.get('/hall-of-fame', getHallOfFame);
router.get('/leaderboard', getLeaderboard);
router.post('/', createDonor);
router.post('/transfer', transferCard);

module.exports = router;