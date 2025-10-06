import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import {
    // Wallet
    registerWallet,
    getMyWalletAddress,
    getOrgWallets,
    // Balance & Account
    getMyBalance,
    getBalance,
    getMyAccountDetails,
    getAccountDetails,
    // Token Operations
    mintTokens,
    transfer,
    burnTokens,
    // Transactions
    getMyTransactions,
    getAllTransactions,
    getTransactionHistory,
    getBurnHistory,
    getMintHistory,
    // Compliance
    updateComplianceStatus,
    updateKyc,
    checkOfac,
    // Reports
    generateReserveReport,
    // System
    getSystemInfo,
} from "../services/api";

import type {
    Transaction,
    KycData,
    OfacResponse,
    MinReport,
    RawTransaction
} from "../types";

// ==================== WALLET HOOKS ====================
export const useRegisterWallet = () => {
    const queryClient = useQueryClient();

    return useMutation<any, Error, string>({
        mutationFn: (accountType: string = "corporate") => registerWallet(accountType),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ["myWallet"] });
            queryClient.invalidateQueries({ queryKey: ["myBalance"] });
            queryClient.invalidateQueries({ queryKey: ["myAccountDetails"] });
            queryClient.invalidateQueries({ queryKey: ["orgWallets"] });
        },
    });
};

export const useMyWalletAddress = () => {
    return useQuery<{ walletAddress: string }, Error>({
        queryKey: ["myWallet"],
        queryFn: getMyWalletAddress,
        staleTime: 1000 * 60 * 10, // 10 minutos
        refetchOnWindowFocus: false,
        retry: 2,
    });
};

export const useOrgWallets = () => {
    return useQuery<any[], Error>({
        queryKey: ["orgWallets"],
        queryFn: getOrgWallets,
        staleTime: 1000 * 60 * 5, // 5 minutos
        refetchOnWindowFocus: true,
        retry: 2,
    });
};

// ==================== BALANCE & ACCOUNT HOOKS ====================
export const useMyBalance = () => {
    return useQuery<{ balance: string }, Error>({
        queryKey: ["myBalance"],
        queryFn: getMyBalance,
        staleTime: 1000 * 60 * 2, // 2 minutos
        refetchOnWindowFocus: true,
        retry: 2,
    });
};

export const useBalance = (walletAddress: string) => {
    return useQuery<{ balance: string; walletAddress: string }, Error>({
        queryKey: ["balance", walletAddress],
        queryFn: () => getBalance(walletAddress),
        staleTime: 1000 * 60 * 2, // 2 minutos
        refetchOnWindowFocus: true,
        retry: 2,
        enabled: !!walletAddress,
    });
};

export const useMyAccountDetails = () => {
    return useQuery<any, Error>({
        queryKey: ["myAccountDetails"],
        queryFn: getMyAccountDetails,
        staleTime: 1000 * 60 * 5, // 5 minutos
        refetchOnWindowFocus: false,
        retry: 2,
    });
};

export const useAccountDetails = (walletAddress: string) => {
    return useQuery<any, Error>({
        queryKey: ["accountDetails", walletAddress],
        queryFn: () => getAccountDetails(walletAddress),
        staleTime: 1000 * 60 * 5, // 5 minutos
        refetchOnWindowFocus: false,
        retry: 2,
        enabled: !!walletAddress,
    });
};

// ==================== TOKEN OPERATIONS HOOKS ====================
export const useMintTokens = () => {
    const queryClient = useQueryClient();

    return useMutation<
        any,
        Error,
        { walletAddress: string; amount: string; reserveProof: string }
    >({
        mutationFn: ({ walletAddress, amount, reserveProof }) =>
            mintTokens(walletAddress, amount, reserveProof),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ["myBalance"] });
            queryClient.invalidateQueries({ queryKey: ["balance"] });
            queryClient.invalidateQueries({ queryKey: ["systemInfo"] });
            queryClient.invalidateQueries({ queryKey: ["mintHistory"] });
            queryClient.invalidateQueries({ queryKey: ["allTransactions"] });
            queryClient.invalidateQueries({ queryKey: ["myTransactions"] });
            queryClient.invalidateQueries({ queryKey: ["orgWallets"] });
        },
    });
};

export const useTransfer = () => {
    const queryClient = useQueryClient();

    return useMutation<
        any,
        Error,
        { recipientWalletAddress: string; amount: string; metadata?: string }
    >({
        mutationFn: ({ recipientWalletAddress, amount, metadata }) =>
            transfer(recipientWalletAddress, amount, metadata),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ["myBalance"] });
            queryClient.invalidateQueries({ queryKey: ["balance"] });
            queryClient.invalidateQueries({ queryKey: ["allTransactions"] });
            queryClient.invalidateQueries({ queryKey: ["myTransactions"] });
            queryClient.invalidateQueries({ queryKey: ["orgWallets"] });
        },
    });
};

export const useBurnTokens = () => {
    const queryClient = useQueryClient();

    return useMutation<
        any,
        Error,
        { amount: string; burnReason?: string }
    >({
        mutationFn: ({ amount, burnReason }) => burnTokens(amount, burnReason),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ["myBalance"] });
            queryClient.invalidateQueries({ queryKey: ["balance"] });
            queryClient.invalidateQueries({ queryKey: ["systemInfo"] });
            queryClient.invalidateQueries({ queryKey: ["burnHistory"] });
            queryClient.invalidateQueries({ queryKey: ["allTransactions"] });
            queryClient.invalidateQueries({ queryKey: ["myTransactions"] });
        },
    });
};

// ==================== TRANSACTIONS HOOKS ====================
export const useMyTransactions = () => {
    return useQuery<RawTransaction[], Error>({
        queryKey: ["myTransactions"],
        queryFn: getMyTransactions,
        staleTime: 1000 * 60 * 2, // 2 minutos
        refetchOnWindowFocus: true,
        retry: 2,
    });
};

export const useAllTransactions = () => {
    return useQuery<RawTransaction[], Error>({
        queryKey: ["allTransactions"],
        queryFn: getAllTransactions,
        staleTime: 1000 * 60 * 3,
        refetchOnWindowFocus: true,
        retry: 2,
    });
};

export const useTransactionHistory = (startKey: string, endKey: string) => {
    return useQuery<Transaction[], Error>({
        queryKey: ["transactionHistory", startKey, endKey],
        queryFn: () => getTransactionHistory(startKey, endKey),
        staleTime: 1000 * 60 * 5, // 5 minutos
        refetchOnWindowFocus: false,
        retry: 2,
        enabled: !!startKey && !!endKey,
    });
};

export const useBurnHistory = () => {
    return useQuery<Transaction[], Error>({
        queryKey: ["burnHistory"],
        queryFn: getBurnHistory,
        staleTime: 1000 * 60 * 5, // 5 minutos
        refetchOnWindowFocus: false,
        retry: 2,
    });
};

export const useMintHistory = () => {
    return useQuery<MinReport[], Error>({
        queryKey: ["mintHistory"],
        queryFn: async () => {
            const mintData = await getMintHistory();
            return mintData.map((item: any) => ({
                key: item.Key,
                record: item.Record,
            }));
        },
        staleTime: 1000 * 60 * 5,
        refetchOnWindowFocus: false,
        retry: 2,
    });
};

// ==================== COMPLIANCE HOOKS ====================
export const useUpdateComplianceStatus = () => {
    const queryClient = useQueryClient();

    return useMutation<
        any,
        Error,
        { walletAddress: string; kycStatus: string; riskScore: string }
    >({
        mutationFn: ({ walletAddress, kycStatus, riskScore }) =>
            updateComplianceStatus(walletAddress, kycStatus, riskScore),
        onSuccess: (_, variables) => {
            queryClient.invalidateQueries({
                queryKey: ["accountDetails", variables.walletAddress]
            });
            queryClient.invalidateQueries({ queryKey: ["myAccountDetails"] });
            queryClient.invalidateQueries({ queryKey: ["orgWallets"] });
        },
    });
};

export const useUpdateKyc = () => {
    return useMutation<any, Error, KycData>({
        mutationFn: (data: KycData) => updateKyc(data),
    });
};

export const useCheckOfac = () => {
    return useMutation<OfacResponse, Error, string>({
        mutationFn: (account: string) => checkOfac(account),
    });
};

// ==================== REPORTS HOOKS ====================
export const useGenerateReserveReport = () => {
    const queryClient = useQueryClient();

    return useMutation<any, Error, string | undefined>({
        mutationFn: (reportDate?: string) => generateReserveReport(reportDate),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ["systemInfo"] });
        },
    });
};

// ==================== SYSTEM HOOKS ====================
export const useSystemInfo = () => {
    return useQuery<any, Error>({
        queryKey: ["systemInfo"],
        queryFn: getSystemInfo,
        staleTime: 1000 * 60 * 5,
        refetchOnWindowFocus: true,
        retry: 2,
    });
};