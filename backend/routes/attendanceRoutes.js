const express = require('express');
const router = express.Router();
const attendanceController = require('../controllers/attendanceController');
const { authenticateToken } = require('../middleware/auth');
const { apiLimiter } = require('../middleware/rateLimiter');

router.post('/mark', authenticateToken, apiLimiter, attendanceController.markAttendance);

module.exports = router;
