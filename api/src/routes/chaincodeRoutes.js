const express = require('express');
const {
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
} = require('../controllers/chaincodeController');

const router = express.Router();

// ==================== WALLET MANAGEMENT ====================
// Registrar nueva wallet
router.post('/wallet/register', registerWallet);

// Obtener mi wallet address
router.get('/wallet/my-address', getMyWalletAddress);

// Obtener todas las wallets de mi organización
router.get('/wallet/org-wallets', getOrgWallets);

// ==================== BALANCE & ACCOUNT ====================
// Obtener mi balance
router.get('/balance/my', getMyBalance);  // Específica primero
router.get('/balance/:walletAddress', getBalance);  // Dinámica después

// Obtener mis detalles de cuenta
router.get('/account/my', getAccountDetails);

// Obtener detalles de cuenta específica
router.get('/account/:walletAddress', getAccountDetails);

// ==================== TOKEN OPERATIONS ====================
// Mintear tokens (solo Sunwest)
router.post('/mint', mintTokens);

// Transferir tokens
router.post('/transfer', transfer);

// Quemar tokens (solo Sunwest)
router.post('/burn', burnTokens);

// ==================== TRANSACTIONS ====================
// Obtener mis transacciones
router.get('/transactions/my', getMyTransactions);

// Obtener todas las transacciones
router.get('/transactions/all', getAllTransactions);

// Obtener historial de transacciones con rango
router.get('/transactions/history', getTransactionHistory);

// Obtener historial de burns
router.get('/transactions/burn-history', getBurnHistory);

// Obtener historial de mints
router.get('/transactions/mint-history', getMintHistory);

// ==================== COMPLIANCE ====================
// Actualizar estado de compliance (solo Sunwest y FCI)
router.post('/compliance/update', updateComplianceStatus);

// ==================== REPORTS ====================
// Generar reporte de reservas (solo Sunwest)
router.post('/report/reserve', generateReserveReport);

// ==================== SYSTEM INFO ====================
// Obtener información del sistema
router.get('/system/info', getSystemInfo);

module.exports = router;