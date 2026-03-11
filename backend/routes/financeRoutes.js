const express = require('express');
const router = express.Router();
const financeController = require('../controllers/financeController');
const { authenticateToken } = require('../middleware/auth');

router.get('/salary', authenticateToken, financeController.getSalary);
router.get('/bill', authenticateToken, financeController.getBill);
router.post('/leave', authenticateToken, financeController.requestLeave);

module.exports = router;
