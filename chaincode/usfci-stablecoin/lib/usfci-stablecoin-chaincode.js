'use strict';

const { Contract } = require('fabric-contract-api');
const crypto = require('crypto');

class USFCIStablecoinContract extends Contract {

    // ==================== INITIALIZATION ====================

    async initLedger(ctx) {
        const txTimestamp = new Date(ctx.stub.getTxTimestamp().seconds * 1000).toISOString();

        const systemConfig = {
            docType: 'systemConfig',
            tokenName: 'USFCI',
            tokenSymbol: 'USFCI',
            totalSupply: '0',
            reserveBank: 'Sunwest Bank',
            complianceEnabled: true,
            maxTransactionAmount: '10000000',
            dailyReserveReportRequired: true
        };

        await ctx.stub.putState('SYSTEM_CONFIG', Buffer.from(JSON.stringify(systemConfig)));

        // Crear cuentas institucionales con wallet addresses determinísticas
        const orgs = [
            { mspId: 'SunwestMSP', type: 'institutional' },
            { mspId: 'FCIMSP', type: 'institutional' },
            { mspId: 'GoldmanMSP', type: 'institutional' }
        ];

        for (const org of orgs) {
            // Generar wallet address determinística basada en MSP ID
            const walletAddress = crypto.createHash('sha256')
                .update(org.mspId)
                .digest('hex');

            const account = {
                docType: 'account',
                walletAddress: walletAddress,
                mspId: org.mspId,
                balance: '0',
                frozenBalance: '0',
                lastActivity: txTimestamp,
                kycStatus: 'approved',
                riskScore: 'low',
                accountType: org.type,
                createdAt: txTimestamp
            };

            // Guardar cuenta por wallet address
            await ctx.stub.putState(walletAddress, Buffer.from(JSON.stringify(account)));

            // Crear índice MSP -> wallet address
            await ctx.stub.putState(`MSP_${org.mspId}`, Buffer.from(walletAddress));
        }
    }

    // ==================== WALLET MANAGEMENT ====================

    /**
     * Obtiene la wallet address del MSP caller
     */
    async _getCallerWalletAddress(ctx) {
        const clientID = ctx.clientIdentity.getID(); // ← Identificador ÚNICO del usuario
        const clientIDHash = crypto.createHash('sha256').update(clientID).digest('hex');

        // Buscar la wallet del usuario específico
        const walletIndexKey = `USER_WALLET_${clientIDHash}`;
        const walletAddressBytes = await ctx.stub.getState(walletIndexKey);

        if (!walletAddressBytes || walletAddressBytes.length === 0) {
            throw new Error(`No wallet registered for user. Please call registerWallet first.`);
        }

        return walletAddressBytes.toString();
    }

    /**
     * Verifica si una wallet address existe y es válida
     */
    async _validateWalletAddress(ctx, walletAddress) {
        if (!/^[a-fA-F0-9]{64}$/.test(walletAddress)) {
            throw new Error('Invalid wallet address format. Must be 64 hex characters');
        }

        const accountBytes = await ctx.stub.getState(walletAddress);
        if (!accountBytes || accountBytes.length === 0) {
            throw new Error(`Wallet address does not exist: ${walletAddress}`);
        }

        return JSON.parse(accountBytes.toString());
    }

    /**
     * Registrar una nueva wallet
     */
    async registerWallet(ctx, accountType = 'corporate') {
        const clientMSPID = ctx.clientIdentity.getMSPID();
        const clientID = ctx.clientIdentity.getID();

        const clientIDHash = crypto.createHash('sha256').update(clientID).digest('hex');
        const walletIndexKey = `USER_WALLET_${clientIDHash}`;

        // Verificar si este usuario ya tiene wallet
        const existingWalletBytes = await ctx.stub.getState(walletIndexKey);
        if (existingWalletBytes && existingWalletBytes.length > 0) {
            const existingAddress = existingWalletBytes.toString();
            // ✅ Lanzar error en lugar de retornar JSON
            throw new Error(`Wallet already exists for this user: ${existingAddress}`);
        }

        const walletAddress = crypto.createHash('sha256')
            .update(clientID)
            .digest('hex');

        const txTimestamp = new Date(ctx.stub.getTxTimestamp().seconds * 1000).toISOString();

        const account = {
            docType: 'account',
            walletAddress: walletAddress,
            mspId: clientMSPID,
            userId: clientID,
            balance: '0',
            frozenBalance: '0',
            lastActivity: txTimestamp,
            kycStatus: 'pending',
            riskScore: 'medium',
            accountType: accountType,
            createdAt: txTimestamp
        };

        await ctx.stub.putState(walletAddress, Buffer.from(JSON.stringify(account)));
        await ctx.stub.putState(walletIndexKey, Buffer.from(walletAddress));

        return JSON.stringify({
            success: true,
            walletAddress: walletAddress,
            mspId: clientMSPID,
            userId: clientID
        });
    }

    async getOrgWallets(ctx, mspId) {
        const clientMSPID = ctx.clientIdentity.getMSPID();

        // Solo admins pueden ver todas las wallets de su org
        if (clientMSPID !== mspId) {
            throw new Error('Can only view wallets from your own organization');
        }

        // Buscar todas las cuentas que pertenecen a este MSP
        const iterator = await ctx.stub.getStateByPartialCompositeKey('account', []);
        const wallets = [];

        let result = await iterator.next();
        while (!result.done) {
            const key = result.value.key;

            // Solo procesar si es una wallet address (64 caracteres hex)
            if (/^[a-fA-F0-9]{64}$/.test(key)) {
                const accountBytes = result.value.value;
                if (accountBytes && accountBytes.length > 0) {
                    const account = JSON.parse(accountBytes.toString());

                    // Filtrar por MSP
                    if (account.mspId === mspId) {
                        wallets.push({
                            walletAddress: account.walletAddress,
                            userId: account.userId,
                            balance: account.balance,
                            kycStatus: account.kycStatus,
                            createdAt: account.createdAt
                        });
                    }
                }
            }

            result = await iterator.next();
        }

        return JSON.stringify(wallets);
    }

    /**
     * Obtener wallet address del caller actual
     */
    async getMyWalletAddress(ctx) {
        const walletAddress = await this._getCallerWalletAddress(ctx);
        return walletAddress;
    }

    // ==================== TOKEN OPERATIONS ====================

    async mintTokens(ctx, walletAddress, amount, reserveProof) {
        const clientMSPID = ctx.clientIdentity.getMSPID();
        if (clientMSPID !== 'SunwestMSP') {
            throw new Error('Only Sunwest Bank can mint tokens');
        }

        if (!amount || parseFloat(amount) <= 0) {
            throw new Error('Amount must be a positive number');
        }

        if (!reserveProof) {
            throw new Error('Reserve proof is required for minting');
        }

        // Validar wallet del destinatario
        const recipientAccount = await this._validateWalletAddress(ctx, walletAddress);
        const newBalance = (parseFloat(recipientAccount.balance) + parseFloat(amount)).toString();
        const txTimestamp = new Date(ctx.stub.getTxTimestamp().seconds * 1000).toISOString();

        recipientAccount.balance = newBalance;
        recipientAccount.lastActivity = txTimestamp;

        await ctx.stub.putState(walletAddress, Buffer.from(JSON.stringify(recipientAccount)));

        // Actualizar supply total
        const systemConfigBytes = await ctx.stub.getState('SYSTEM_CONFIG');
        const systemConfig = JSON.parse(systemConfigBytes.toString());
        systemConfig.totalSupply = (parseFloat(systemConfig.totalSupply) + parseFloat(amount)).toString();
        await ctx.stub.putState('SYSTEM_CONFIG', Buffer.from(JSON.stringify(systemConfig)));

        // Registro de mint
        const mintRecord = {
            docType: 'mintTransaction',
            txId: ctx.stub.getTxID(),
            amount: amount,
            recipientAddress: walletAddress,
            recipientMspId: recipientAccount.mspId,
            reserveProof: reserveProof,
            timestamp: txTimestamp,
            minter: clientMSPID
        };

        await ctx.stub.putState(`MINT_${ctx.stub.getTxID()}`, Buffer.from(JSON.stringify(mintRecord)));

        ctx.stub.setEvent('TokensMinted', Buffer.from(JSON.stringify({
            amount: amount,
            recipientAddress: walletAddress,
            txId: ctx.stub.getTxID()
        })));

        return JSON.stringify({
            success: true,
            recipientAddress: walletAddress,
            newBalance: newBalance,
            txId: ctx.stub.getTxID()
        });
    }

    async burnTokens(ctx, amount, burnReason) {
        const clientMSPID = ctx.clientIdentity.getMSPID();
        if (clientMSPID !== 'SunwestMSP') {
            throw new Error('Only Sunwest Bank can burn tokens');
        }

        const senderAddress = await this._getCallerWalletAddress(ctx);

        if (!amount || parseFloat(amount) <= 0) {
            throw new Error('Amount must be a positive number');
        }

        const account = await this._validateWalletAddress(ctx, senderAddress);

        if (parseFloat(account.balance) < parseFloat(amount)) {
            throw new Error('Insufficient balance for burning');
        }

        account.balance = (parseFloat(account.balance) - parseFloat(amount)).toString();
        const txTimestamp = new Date(ctx.stub.getTxTimestamp().seconds * 1000).toISOString();
        account.lastActivity = txTimestamp;

        await ctx.stub.putState(senderAddress, Buffer.from(JSON.stringify(account)));

        // Actualizar supply
        const systemConfigBytes = await ctx.stub.getState('SYSTEM_CONFIG');
        const systemConfig = JSON.parse(systemConfigBytes.toString());
        systemConfig.totalSupply = (parseFloat(systemConfig.totalSupply) - parseFloat(amount)).toString();
        await ctx.stub.putState('SYSTEM_CONFIG', Buffer.from(JSON.stringify(systemConfig)));

        const burnRecord = {
            docType: 'burnTransaction',
            txId: ctx.stub.getTxID(),
            amount: amount,
            burnerAddress: senderAddress,
            burnerMspId: account.mspId,
            reason: burnReason,
            timestamp: txTimestamp
        };

        await ctx.stub.putState(`BURN_${ctx.stub.getTxID()}`, Buffer.from(JSON.stringify(burnRecord)));

        ctx.stub.setEvent('TokensBurned', Buffer.from(JSON.stringify({
            amount: amount,
            burnerAddress: senderAddress,
            txId: ctx.stub.getTxID()
        })));

        return JSON.stringify({
            success: true,
            newBalance: account.balance,
            txId: ctx.stub.getTxID()
        });
    }

    async transfer(ctx, recipientWalletAddress, amount, metadata) {
        const senderAddress = await this._getCallerWalletAddress(ctx);

        if (!amount || parseFloat(amount) <= 0) {
            throw new Error('Transfer amount must be a positive number');
        }

        if (senderAddress === recipientWalletAddress) {
            throw new Error('Cannot transfer to yourself');
        }

        // Validar wallets
        const senderAccount = await this._validateWalletAddress(ctx, senderAddress);
        const recipientAccount = await this._validateWalletAddress(ctx, recipientWalletAddress);

        // Verificar límites
        const systemConfigBytes = await ctx.stub.getState('SYSTEM_CONFIG');
        const systemConfig = JSON.parse(systemConfigBytes.toString());

        if (parseFloat(amount) > parseFloat(systemConfig.maxTransactionAmount)) {
            throw new Error(`Transaction exceeds maximum limit of ${systemConfig.maxTransactionAmount}`);
        }

        // Compliance
        if (senderAccount.kycStatus !== 'approved' || recipientAccount.kycStatus !== 'approved') {
            throw new Error('Both parties must have approved KYC status');
        }

        if (parseFloat(senderAccount.balance) < parseFloat(amount)) {
            throw new Error('Insufficient balance');
        }

        // Actualizar balances
        senderAccount.balance = (parseFloat(senderAccount.balance) - parseFloat(amount)).toString();
        recipientAccount.balance = (parseFloat(recipientAccount.balance) + parseFloat(amount)).toString();

        const txTimestamp = new Date(ctx.stub.getTxTimestamp().seconds * 1000).toISOString();
        senderAccount.lastActivity = txTimestamp;
        recipientAccount.lastActivity = txTimestamp;

        await ctx.stub.putState(senderAddress, Buffer.from(JSON.stringify(senderAccount)));
        await ctx.stub.putState(recipientWalletAddress, Buffer.from(JSON.stringify(recipientAccount)));

        // Registro de transferencia
        const transferRecord = {
            docType: 'transfer',
            txId: ctx.stub.getTxID(),
            senderAddress: senderAddress,
            senderMspId: senderAccount.mspId,
            recipientAddress: recipientWalletAddress,
            recipientMspId: recipientAccount.mspId,
            amount: amount,
            metadata: metadata,
            timestamp: txTimestamp,
            settlementType: 'instant'
        };

        await ctx.stub.putState(`TRANSFER_${ctx.stub.getTxID()}`, Buffer.from(JSON.stringify(transferRecord)));

        ctx.stub.setEvent('TokensTransferred', Buffer.from(JSON.stringify({
            senderAddress: senderAddress,
            recipientAddress: recipientWalletAddress,
            amount: amount,
            txId: ctx.stub.getTxID()
        })));

        return JSON.stringify({
            success: true,
            senderAddress: senderAddress,
            recipientAddress: recipientWalletAddress,
            senderBalance: senderAccount.balance,
            recipientBalance: recipientAccount.balance,
            txId: ctx.stub.getTxID()
        });
    }

    // ==================== QUERY FUNCTIONS ====================

    async getMyBalance(ctx) {
        const walletAddress = await this._getCallerWalletAddress(ctx);
        const account = await this._validateWalletAddress(ctx, walletAddress);
        return account.balance;
    }


    async getBalance(ctx, walletAddress) {
        if (!walletAddress) {
            walletAddress = await this._getCallerWalletAddress(ctx);
        }

        const account = await this._validateWalletAddress(ctx, walletAddress);
        return account.balance;
    }

    async getAccountDetails(ctx, walletAddress) {
        if (!walletAddress) {
            walletAddress = await this._getCallerWalletAddress(ctx);
        }

        const account = await this._validateWalletAddress(ctx, walletAddress);
        return JSON.stringify(account);
    }

    async getAllTransactions(ctx) {
        const iterator = await ctx.stub.getStateByRange('TRANSFER_', 'TRANSFER_~');
        const allResults = [];

        let result = await iterator.next();
        while (!result.done) {
            const strValue = Buffer.from(result.value.value.toString()).toString('utf8');
            let record;
            try {
                record = JSON.parse(strValue);
            } catch (err) {
                console.log(err);
                record = strValue;
            }
            allResults.push({ Key: result.value.key, Record: record });
            result = await iterator.next();
        }

        return JSON.stringify(allResults);
    }

    async getTransactionHistory(ctx, startKey, endKey) {
        if (!startKey || !endKey) {
            throw new Error('Both startKey and endKey are required');
        }

        const iterator = await ctx.stub.getStateByRange(startKey, endKey);
        const allResults = [];

        let result = await iterator.next();
        while (!result.done) {
            const strValue = Buffer.from(result.value.value.toString()).toString('utf8');
            let record;
            try {
                record = JSON.parse(strValue);
            } catch (err) {
                console.log(err);
                record = strValue;
            }
            allResults.push({ Key: result.value.key, Record: record });
            result = await iterator.next();
        }

        return JSON.stringify(allResults);
    }

    /**
 * Obtener todas las transacciones del caller (como sender o recipient)
 * Incluye un campo 'direction' para saber si fue sent o received
 */
    async getMyTransactions(ctx) {
        const myAddress = await this._getCallerWalletAddress(ctx);

        const iterator = await ctx.stub.getStateByRange('TRANSFER_', 'TRANSFER_~');
        const results = [];

        let result = await iterator.next();
        while (!result.done) {
            const strValue = Buffer.from(result.value.value.toString()).toString('utf8');
            try {
                const record = JSON.parse(strValue);

                // Determinar si fue enviada o recibida
                if (record.senderAddress === myAddress) {
                    results.push({
                        Key: result.value.key,
                        Record: { ...record, direction: 'sent' }
                    });
                } else if (record.recipientAddress === myAddress) {
                    results.push({
                        Key: result.value.key,
                        Record: { ...record, direction: 'received' }
                    });
                }
            } catch (err) {
                console.log(err);
            }
            result = await iterator.next();
        }

        return JSON.stringify(results);
    }


    async generateReserveReport(ctx, reportDate) {
        const clientMSPID = ctx.clientIdentity.getMSPID();
        if (clientMSPID !== 'SunwestMSP') {
            throw new Error('Only Sunwest Bank can generate reserve reports');
        }

        if (!reportDate) {
            reportDate = new Date(ctx.stub.getTxTimestamp().seconds * 1000)
                .toISOString().split('T')[0];
        }

        const systemConfigBytes = await ctx.stub.getState('SYSTEM_CONFIG');
        const systemConfig = JSON.parse(systemConfigBytes.toString());

        // Obtener todas las cuentas institucionales
        const mspIds = ['SunwestMSP', 'FCIMSP', 'GoldmanMSP'];
        const accountBalances = {};
        let circulatingSupply = 0;

        for (const mspId of mspIds) {
            try {
                const mspIndexBytes = await ctx.stub.getState(`MSP_${mspId}`);
                if (mspIndexBytes && mspIndexBytes.length > 0) {
                    const walletAddress = mspIndexBytes.toString();
                    const accountBytes = await ctx.stub.getState(walletAddress);
                    if (accountBytes && accountBytes.length > 0) {
                        const accountData = JSON.parse(accountBytes.toString());
                        accountBalances[mspId] = {
                            address: walletAddress,
                            balance: accountData.balance
                        };
                        circulatingSupply += parseFloat(accountData.balance);
                    }
                }
            } catch (err) {
                console.log(`Error getting balance for ${mspId}: ${err.message}`);
            }
        }

        const txTimestamp = new Date(ctx.stub.getTxTimestamp().seconds * 1000).toISOString();
        const reserveReport = {
            docType: 'reserveReport',
            reportDate: reportDate,
            totalSupply: systemConfig.totalSupply,
            circulatingSupply: circulatingSupply.toString(),
            reserveRatio: '1.000000',
            accountBalances: accountBalances,
            timestamp: txTimestamp,
            reportedBy: clientMSPID
        };

        await ctx.stub.putState(
            `RESERVE_REPORT_${reportDate}`,
            Buffer.from(JSON.stringify(reserveReport))
        );

        ctx.stub.setEvent('ReserveReportGenerated', Buffer.from(JSON.stringify({
            reportDate: reportDate,
            totalSupply: systemConfig.totalSupply,
            circulatingSupply: circulatingSupply.toString()
        })));

        return JSON.stringify(reserveReport);
    }

    async updateComplianceStatus(ctx, walletAddress, kycStatus, riskScore) {
        const clientMSPID = ctx.clientIdentity.getMSPID();
        if (clientMSPID !== 'SunwestMSP' && clientMSPID !== 'FCIMSP') {
            throw new Error('Only Sunwest or FCI can update compliance status');
        }

        const account = await this._validateWalletAddress(ctx, walletAddress);
        account.kycStatus = kycStatus;
        account.riskScore = riskScore;
        account.lastActivity = new Date(ctx.stub.getTxTimestamp().seconds * 1000).toISOString();

        await ctx.stub.putState(walletAddress, Buffer.from(JSON.stringify(account)));

        return JSON.stringify({
            success: true,
            walletAddress: walletAddress,
            mspId: account.mspId,
            kycStatus: kycStatus,
            riskScore: riskScore
        });
    }

    async getSystemInfo(ctx) {
        const systemConfigBytes = await ctx.stub.getState('SYSTEM_CONFIG');
        if (!systemConfigBytes || systemConfigBytes.length === 0) {
            throw new Error('System not initialized');
        }

        return systemConfigBytes.toString();
    }
}

module.exports = USFCIStablecoinContract;