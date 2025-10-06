const { getContract } = require('../utils/fabricUtils');

/**
 * Registrar nueva wallet
 */
const registerWallet = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { accountType } = req.body;

    const result = await contract.submitTransaction(
      'registerWallet',
      accountType || 'corporate'
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Wallet registration failed: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener la wallet address del usuario actual
 */
const getMyWalletAddress = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const result = await contract.evaluateTransaction('getMyWalletAddress');
    res.json({ walletAddress: result.toString() });
  } catch (error) {
    res.status(500).json({ error: `Failed to get wallet address: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener balance propio
 */
const getMyBalance = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const result = await contract.evaluateTransaction('getMyBalance');
    res.json({ balance: result.toString() });
  } catch (error) {
    res.status(500).json({ error: `Failed to get my balance: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener balance de una wallet específica
 */
const getBalance = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { walletAddress } = req.params;

    if (!walletAddress) {
      return res.status(400).json({ error: 'walletAddress is required' });
    }

    const result = await contract.evaluateTransaction('getBalance', walletAddress);
    res.json({
      balance: result.toString(),
      walletAddress: walletAddress
    });
  } catch (error) {
    res.status(500).json({ error: `Failed to get balance: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};


/**
 * Obtener detalles completos de una cuenta
 */
const getAccountDetails = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { walletAddress } = req.params;

    const result = await contract.evaluateTransaction(
      'getAccountDetails',
      walletAddress || ''
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get account details: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener todas las wallets de una organización
 */
const getOrgWallets = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    // Usar el MSP del usuario autenticado
    const result = await contract.evaluateTransaction('getOrgWallets', req.mspId);
    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get org wallets: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Mintear tokens (solo Sunwest)
 */
const mintTokens = async (req, res) => {
  if (req.role !== 'sunwest') {
    return res.status(403).json({ error: 'Only Sunwest can mint tokens' });
  }

  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { walletAddress, amount, reserveProof } = req.body;

    if (!walletAddress || !amount || !reserveProof) {
      return res.status(400).json({
        error: 'walletAddress, amount, and reserveProof are required'
      });
    }

    const result = await contract.submitTransaction(
      'mintTokens',
      walletAddress,
      amount,
      reserveProof
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Mint failed: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Quemar tokens (solo Sunwest)
 */
const burnTokens = async (req, res) => {
  if (req.role !== 'sunwest') {
    return res.status(403).json({ error: 'Only Sunwest can burn tokens' });
  }

  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { amount, burnReason } = req.body;

    if (!amount) {
      return res.status(400).json({ error: 'amount is required' });
    }

    const result = await contract.submitTransaction(
      'burnTokens',
      amount,
      burnReason || 'redemption'
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Burn failed: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Transferir tokens
 */
const transfer = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { recipientWalletAddress, amount, metadata } = req.body;

    if (!recipientWalletAddress || !amount) {
      return res.status(400).json({
        error: 'recipientWalletAddress and amount are required'
      });
    }

    const result = await contract.submitTransaction(
      'transfer',
      recipientWalletAddress,
      amount,
      metadata || ''
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Transfer failed: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener todas las transacciones
 */
const getAllTransactions = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const result = await contract.evaluateTransaction('getAllTransactions');
    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get transactions: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener mis transacciones (enviadas y recibidas)
 */
const getMyTransactions = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const result = await contract.evaluateTransaction('getMyTransactions');
    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get transactions: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener historial de transacciones con rango
 */
const getTransactionHistory = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { startKey, endKey } = req.query;

    if (!startKey || !endKey) {
      return res.status(400).json({
        error: 'startKey and endKey query parameters are required'
      });
    }

    const result = await contract.evaluateTransaction(
      'getTransactionHistory',
      startKey,
      endKey
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get transaction history: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener historial de burns
 */
const getBurnHistory = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const result = await contract.evaluateTransaction(
      'getTransactionHistory',
      'BURN_',
      'BURN_~'
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get burn history: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener historial de mints
 */
const getMintHistory = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const result = await contract.evaluateTransaction(
      'getTransactionHistory',
      'MINT_',
      'MINT_~'
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get mint history: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Actualizar estado de compliance (solo Sunwest y FCI)
 */
const updateComplianceStatus = async (req, res) => {
  if (req.role !== 'sunwest' && req.role !== 'fci') {
    return res.status(403).json({
      error: 'Only Sunwest or FCI can update compliance status'
    });
  }

  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { walletAddress, kycStatus, riskScore } = req.body;

    if (!walletAddress || !kycStatus || !riskScore) {
      return res.status(400).json({
        error: 'walletAddress, kycStatus, and riskScore are required'
      });
    }

    const result = await contract.submitTransaction(
      'updateComplianceStatus',
      walletAddress,
      kycStatus,
      riskScore
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Compliance update failed: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Generar reporte de reservas (solo Sunwest)
 */
const generateReserveReport = async (req, res) => {
  if (req.role !== 'sunwest') {
    return res.status(403).json({ error: 'Only Sunwest can generate reports' });
  }

  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const { reportDate } = req.body;

    const result = await contract.submitTransaction(
      'generateReserveReport',
      reportDate || ''
    );

    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Report generation failed: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

/**
 * Obtener información del sistema
 */
const getSystemInfo = async (req, res) => {
  let gateway;
  try {
    const { contract, gateway: gw } = await getContract(req.userId);
    gateway = gw;

    const result = await contract.evaluateTransaction('getSystemInfo');
    res.json(JSON.parse(result.toString()));
  } catch (error) {
    res.status(500).json({ error: `Failed to get system info: ${error.message}` });
  } finally {
    if (gateway) gateway.disconnect();
  }
};

module.exports = {
  registerWallet,
  getMyWalletAddress,
  getMyBalance,
  getBalance,
  getAccountDetails,
  getOrgWallets,
  mintTokens,
  burnTokens,
  transfer,
  getAllTransactions,
  getMyTransactions,
  getTransactionHistory,
  getBurnHistory,
  getMintHistory,
  updateComplianceStatus,
  generateReserveReport,
  getSystemInfo
};