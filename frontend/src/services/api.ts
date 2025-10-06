import axios from 'axios';
import type { AuthResponse, Transaction, KycData, OfacResponse, MinReport, RawTransaction } from '../types';
import { toast } from 'react-toastify';

const API_URL = import.meta.env.VITE_API_URL || 'http://localhost:3000';

const api = axios.create({
  baseURL: API_URL,
  headers: { 'Content-Type': 'application/json' }
});

// Interceptor para añadir el token a las solicitudes
api.interceptors.request.use(
  (config) => {
    const token = localStorage.getItem('token');
    if (token) {
      config.headers.Authorization = `Bearer ${token}`;
    }
    console.log('Request:', config);
    return config;
  },
  (error) => {
    console.error('Request Error:', error);
    return Promise.reject(error);
  }
);

// Interceptor para manejar respuestas y errores
api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401 && error.response?.data?.error === 'Invalid token') {
      toast.error('Session expired. Please log in again.');
      localStorage.removeItem('token');
      window.location.href = '/login';
    }
    console.error('Response Error:', error.response || error.message);
    return Promise.reject(error);
  }
);

// ==================== AUTH ====================
export const login = async (userId: string,password:string): Promise<AuthResponse> => {
  const response = await api.post('/auth/login', { userId,password });
  return response.data;
};

// ==================== WALLET MANAGEMENT ====================
export const registerWallet = async (accountType: string = 'corporate'): Promise<any> => {
  const response = await api.post('/chaincode/wallet/register', { accountType });
  return response.data;
};

export const getMyWalletAddress = async (): Promise<{ walletAddress: string }> => {
  const response = await api.get('/chaincode/wallet/my-address');
  return response.data;
};

export const getOrgWallets = async (): Promise<any[]> => {
  const response = await api.get('/chaincode/wallet/org-wallets');
  return response.data;
};

// ==================== BALANCE & ACCOUNT ====================
export const getMyBalance = async (): Promise<{ balance: string }> => {
  const response = await api.get('/chaincode/balance/my');
  return response.data;
};

export const getBalance = async (walletAddress: string): Promise<{ balance: string; walletAddress: string }> => {
  const response = await api.get(`/chaincode/balance/${walletAddress}`);
  return response.data;
};

export const getMyAccountDetails = async (): Promise<any> => {
  const response = await api.get('/chaincode/account/my');
  return response.data;
};

export const getAccountDetails = async (walletAddress: string): Promise<any> => {
  const response = await api.get(`/chaincode/account/${walletAddress}`);
  return response.data;
};

// ==================== TOKEN OPERATIONS ====================
export const mintTokens = async (
  walletAddress: string,
  amount: string,
  reserveProof: string
): Promise<any> => {
  const response = await api.post('/chaincode/mint', {
    walletAddress,
    amount,
    reserveProof
  });
  return response.data;
};

export const transfer = async (
  recipientWalletAddress: string,
  amount: string,
  metadata?: string
): Promise<any> => {
  const response = await api.post('/chaincode/transfer', {
    recipientWalletAddress,
    amount,
    metadata
  });
  return response.data;
};

export const burnTokens = async (amount: string, burnReason?: string): Promise<any> => {
  const response = await api.post('/chaincode/burn', {
    amount,
    burnReason: burnReason || 'redemption'
  });
  return response.data;
};

// ==================== TRANSACTIONS ====================
export const getMyTransactions = async (): Promise<RawTransaction[]> => {
  const response = await api.get('/chaincode/transactions/my');
  return response.data;
};

export const getAllTransactions = async (): Promise<RawTransaction[]> => {
  const response = await api.get('/chaincode/transactions/all');
  return response.data as RawTransaction[];
};

export const getTransactionHistory = async (
  startKey: string,
  endKey: string
): Promise<Transaction[]> => {
  const response = await api.get('/chaincode/transactions/history', {
    params: { startKey, endKey }
  });
  return response.data;
};

export const getBurnHistory = async (): Promise<Transaction[]> => {
  const response = await api.get('/chaincode/transactions/burn-history');
  return response.data;
};

export const getMintHistory = async (): Promise<MinReport[]> => {
  const response = await api.get('/chaincode/transactions/mint-history');
  return response.data;
};

// ==================== COMPLIANCE ====================
export const updateComplianceStatus = async (
  walletAddress: string,
  kycStatus: string,
  riskScore: string
): Promise<any> => {
  const response = await api.post('/chaincode/compliance/update', {
    walletAddress,
    kycStatus,
    riskScore
  });
  return response.data;
};

export const updateKyc = async (data: KycData): Promise<any> => {
  const response = await api.post('/compliance/kyc', data);
  return response.data;
};

export const checkOfac = async (account: string): Promise<OfacResponse> => {
  const response = await api.post('/compliance/ofac', { account });
  return response.data;
};

// ==================== REPORTS ====================
export const generateReserveReport = async (reportDate?: string): Promise<any> => {
  const response = await api.post('/chaincode/report/reserve', {
    reportDate: reportDate || ''
  });
  return response.data;
};

// ==================== SYSTEM INFO ====================
export const getSystemInfo = async (): Promise<any> => {
  const response = await api.get('/chaincode/system/info');
  return response.data;
};