const axios = require('axios');
const { getContract } = require('../utils/fabricUtils');

const updateKyc = async (req, res) => {
  if (req.role !== 'sunwest' && req.role !== 'fci') {
    return res.status(403).json({ error: 'Only Sunwest or FCI can update KYC status' });
  }
  let gateway;
  try {
    const { account, userData } = req.body;
    // Simula integración con Trulioo (reemplaza con tu API real)
    const kycResponse = await axios.post('https://api.trulioo.com/verify', userData, {
      headers: { Authorization: `Bearer ${process.env.TRULIOO_API_KEY}` }
    });
    const kycStatus = kycResponse.data.status === 'approved' ? 'approved' : 'rejected';
    const riskScore = kycResponse.data.riskScore || 'low';
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;
    const result = await contract.submitTransaction('updateComplianceStatus', account.toUpperCase(), kycStatus, riskScore);
    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: 'KYC update failed: ' + error.message });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

const checkOfac = async (req, res) => {
  try {
    const { account } = req.body;
    // Simula verificación OFAC
    const ofacResponse = await axios.get(process.env.OFAC_API_URL, { params: { account } });
    res.json({ isSanctioned: ofacResponse.data.isSanctioned });
  } catch (error) {
    res.status(500).json({ error: 'OFAC check failed: ' + error.message });
  }
};

module.exports = { updateKyc, checkOfac };