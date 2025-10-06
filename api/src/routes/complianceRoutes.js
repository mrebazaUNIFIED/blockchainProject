const express = require('express');
const { updateKyc, checkOfac } = require('../controllers/complianceController');

const router = express.Router();

router.post('/kyc', updateKyc);
router.post('/ofac', checkOfac);

module.exports = router;