const express = require('express');
const router = express.Router();
const { authenticateToken, requireAdmin } = require('../middleware/auth');
const userController = require('../controllers/userController');

router.post('/create', authenticateToken, requireAdmin, userController.createUser);

router.post('/register-face', authenticateToken, userController.registerFace);
router.get('/:id/embedding', authenticateToken, userController.getEmbedding);

module.exports = router;
