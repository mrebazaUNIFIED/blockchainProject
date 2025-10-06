export interface User {
  userId: string;
  mspId: string;
  displayName:string
  role: 'sunwest' | 'fci';
}

export interface JwtPayload extends User {
  iat?: number; // Issued at
  exp?: number; // Expiration
}

export interface AuthResponse {
  token: string;
}

export interface Transaction {
  txId: string;
  type: string;
  amount: string;
  from: string;
  to: string;
  timestamp: string;
  metadata?: string;
}

export interface KycData {
  account: string;
  userData: {
    name: string;
    id: string;
  };
}

export interface OfacResponse {
  isSanctioned: boolean;
}

export interface Record {
  amount: string
  docType: string
  minter: string
  recipientAddress: string
  recipientMspId: string
  reserveProof: string
  timestamp: string
  txId: string
}

export interface MinReport {
  key: string
  record: Record
}



export interface System {
  complianceEnabled: string,
  dailyReserveReportRequired: string,
  docType: string,
  maxTransactionAmount: number,
  reserveBank: string,
  tokenName: string,
  tokenSymbol: string,
  totalSupply: string
}


export interface RawTransaction {
  Key: string;
  Record: {
    amount: string;
    docType: string;
    metadata?: string;
    recipientAddress: string;
    recipientMspId: string;
    senderAddress: string;
    senderMspId: string;
    settlementType: string;
    timestamp: string;
    txId: string;
    direction?: 'sent' | 'received'; // AGREGAR ESTO
  };
}