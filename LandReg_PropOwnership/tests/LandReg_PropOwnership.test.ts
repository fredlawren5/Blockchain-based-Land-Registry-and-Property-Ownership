import { describe, it, expect, beforeEach } from 'vitest';

// Mock contract state
const mockContract = {
  properties: new Map(),
  transactions: new Map(),
  disputes: new Map(),
  mortgages: new Map(),
  users: new Map(),
  ownershipHistory: new Map(),
  boundaries: new Map(),
  documents: new Map(),
  valuations: new Map(),
  taxRecords: new Map(),
  counters: {
    property: 0,
    transaction: 0,
    dispute: 0,
    mortgage: 0
  },
  owner: 'SP_OWNER'
};

// Helper functions simulating contract behavior
function registerUser(address: string, name: string, role: string) {
  mockContract.users.set(address, { name, role, isActive: true });
  return { ok: true };
}

function registerProperty(
  owner: string,
  titleDeed: string,
  propertyType: number,
  areaSqm: number,
  marketValue: number,
  registrationDate: number
) {
  if (areaSqm <= 0) return { err: 110 };
  if (marketValue <= 0) return { err: 104 };

  const propertyId = ++mockContract.counters.property;
  mockContract.properties.set(propertyId, {
    titleDeed,
    owner,
    propertyType,
    areaSqm,
    marketValue,
    registrationDate,
    lastTransferDate: registrationDate,
    status: 1, // Available
    verified: false,
    taxPaid: true
  });
  return { ok: propertyId };
}

function verifyProperty(propertyId: number, verifier: string) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };
  
  const user = mockContract.users.get(verifier);
  if (!user?.isActive && verifier !== mockContract.owner) return { err: 102 };

  property.verified = true;
  return { ok: true };
}

function uploadDocument(
  propertyId: number,
  uploader: string,
  docType: string,
  documentHash: string
) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };
  if (property.owner !== uploader) return { err: 102 };

  const key = `${propertyId}-${docType}`;
  mockContract.documents.set(key, {
    documentHash,
    uploadedBy: uploader,
    verified: false
  });
  return { ok: true };
}

function setBoundaries(
  propertyId: number,
  setter: string,
  north: string,
  south: string,
  east: string,
  west: string,
  surveyedDate: number
) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };

  const user = mockContract.users.get(setter);
  if (property.owner !== setter && !user?.isActive) return { err: 102 };

  mockContract.boundaries.set(propertyId, {
    north,
    south,
    east,
    west,
    surveyedDate,
    surveyor: setter
  });
  return { ok: true };
}

function initiateTransaction(
  propertyId: number,
  seller: string,
  buyer: string,
  agreedPrice: number,
  initiationDate: number
) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };
  if (property.owner !== seller) return { err: 102 };
  if (property.status !== 1) return { err: 108 };
  if (!property.verified) return { err: 109 };
  if (agreedPrice <= 0) return { err: 104 };

  const transactionId = ++mockContract.counters.transaction;
  mockContract.transactions.set(transactionId, {
    propertyId,
    seller,
    buyer,
    agreedPrice,
    initiationDate,
    status: 'pending',
    completed: false
  });

  property.status = 3; // Under Transaction
  return { ok: transactionId };
}

function completeTransfer(
  transactionId: number,
  buyer: string,
  completionDate: number
) {
  const transaction = mockContract.transactions.get(transactionId);
  if (!transaction) return { err: 101 };
  if (transaction.buyer !== buyer) return { err: 102 };
  if (transaction.completed) return { err: 107 };

  const property = mockContract.properties.get(transaction.propertyId);
  if (!property) return { err: 101 };

  // Update ownership
  const previousOwner = property.owner;
  property.owner = buyer;
  property.lastTransferDate = completionDate;
  property.marketValue = transaction.agreedPrice;
  property.status = 2; // Sold

  // Record history
  const historyKey = `${transaction.propertyId}-${Date.now()}`;
  mockContract.ownershipHistory.set(historyKey, {
    previousOwner,
    newOwner: buyer,
    transferDate: completionDate,
    salePrice: transaction.agreedPrice
  });

  transaction.completed = true;
  transaction.status = 'completed';
  return { ok: true };
}

function cancelTransaction(transactionId: number, canceller: string) {
  const transaction = mockContract.transactions.get(transactionId);
  if (!transaction) return { err: 101 };
  if (transaction.seller !== canceller && transaction.buyer !== canceller) {
    return { err: 102 };
  }
  if (transaction.completed) return { err: 107 };

  const property = mockContract.properties.get(transaction.propertyId);
  if (property) {
    property.status = 1; // Available
  }

  transaction.status = 'cancelled';
  return { ok: true };
}

function fileDispute(
  propertyId: number,
  claimant: string,
  respondent: string,
  reason: string,
  disputeDate: number
) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };

  const disputeId = ++mockContract.counters.dispute;
  mockContract.disputes.set(disputeId, {
    propertyId,
    claimant,
    respondent,
    reason,
    disputeDate,
    status: 'pending',
    resolved: false
  });

  property.status = 4; // Disputed
  return { ok: disputeId };
}

function resolveDispute(
  disputeId: number,
  resolver: string,
  winner: string,
  resolutionDate: number
) {
  const user = mockContract.users.get(resolver);
  if (!user?.isActive && resolver !== mockContract.owner) return { err: 100 };

  const dispute = mockContract.disputes.get(disputeId);
  if (!dispute) return { err: 101 };

  const property = mockContract.properties.get(dispute.propertyId);
  if (!property) return { err: 101 };

  dispute.resolved = true;
  dispute.status = 'resolved';
  property.owner = winner;
  property.status = 1; // Available

  return { ok: true };
}

function createMortgage(
  propertyId: number,
  borrower: string,
  lender: string,
  loanAmount: number,
  interestRate: number,
  startDate: number,
  durationMonths: number,
  monthlyPayment: number
) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };
  if (property.owner !== borrower) return { err: 102 };
  if (property.status !== 1) return { err: 105 };
  if (loanAmount <= 0) return { err: 104 };

  const mortgageId = ++mockContract.counters.mortgage;
  mockContract.mortgages.set(mortgageId, {
    propertyId,
    borrower,
    lender,
    loanAmount,
    interestRate,
    startDate,
    durationMonths,
    monthlyPayment,
    outstandingBalance: loanAmount,
    isActive: true
  });

  property.status = 5; // Mortgaged
  return { ok: mortgageId };
}

function payMortgage(mortgageId: number, borrower: string, paymentAmount: number) {
  const mortgage = mockContract.mortgages.get(mortgageId);
  if (!mortgage) return { err: 101 };
  if (mortgage.borrower !== borrower) return { err: 102 };
  if (!mortgage.isActive) return { err: 107 };

  const newBalance = Math.max(0, mortgage.outstandingBalance - paymentAmount);
  mortgage.outstandingBalance = newBalance;
  return { ok: newBalance };
}

function addValuation(
  propertyId: number,
  valuer: string,
  assessedValue: number,
  valuationDate: number
) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };

  const user = mockContract.users.get(valuer);
  if (!user?.isActive) return { err: 102 };

  const valuationKey = `${propertyId}-${Date.now()}`;
  mockContract.valuations.set(valuationKey, {
    valuer,
    valuationDate,
    assessedValue
  });

  property.marketValue = assessedValue;
  return { ok: true };
}

function payPropertyTax(
  propertyId: number,
  payer: string,
  taxYear: number,
  taxAmount: number,
  paymentDate: number
) {
  const property = mockContract.properties.get(propertyId);
  if (!property) return { err: 101 };
  if (property.owner !== payer) return { err: 102 };

  const taxKey = `${propertyId}-${taxYear}`;
  mockContract.taxRecords.set(taxKey, {
    taxAmount,
    paid: true,
    paymentDate,
    paidBy: payer
  });

  property.taxPaid = true;
  return { ok: true };
}

describe('Land Registry System', () => {
  beforeEach(() => {
    mockContract.properties.clear();
    mockContract.transactions.clear();
    mockContract.disputes.clear();
    mockContract.mortgages.clear();
    mockContract.users.clear();
    mockContract.ownershipHistory.clear();
    mockContract.boundaries.clear();
    mockContract.documents.clear();
    mockContract.valuations.clear();
    mockContract.taxRecords.clear();
    mockContract.counters = { property: 0, transaction: 0, dispute: 0, mortgage: 0 };
  });

  describe('User Management', () => {
    it('should register a new user', () => {
      const result = registerUser('SP001', 'John Surveyor', 'surveyor');
      expect(result.ok).toBe(true);
      expect(mockContract.users.get('SP001')).toBeDefined();
    });
  });

  describe('Property Registration', () => {
    it('should register a new property', () => {
      const result = registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      expect(result.ok).toBe(1);
      expect(mockContract.properties.get(1)).toBeDefined();
    });

    it('should reject property with zero area', () => {
      const result = registerProperty('SP_OWNER1', 'TD-001', 1, 0, 100000, 1000);
      expect(result.err).toBe(110);
    });

    it('should reject property with zero market value', () => {
      const result = registerProperty('SP_OWNER1', 'TD-001', 1, 500, 0, 1000);
      expect(result.err).toBe(104);
    });

    it('should verify property by authorized user', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      registerUser('SP_OFFICIAL', 'Official', 'government');
      const result = verifyProperty(1, 'SP_OFFICIAL');
      expect(result.ok).toBe(true);
      expect(mockContract.properties.get(1)?.verified).toBe(true);
    });
  });

  describe('Document Management', () => {
    it('should upload property document', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      const result = uploadDocument(1, 'SP_OWNER1', 'title-deed', 'hash123');
      expect(result.ok).toBe(true);
    });

    it('should reject document upload by non-owner', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      const result = uploadDocument(1, 'SP_OTHER', 'title-deed', 'hash123');
      expect(result.err).toBe(102);
    });
  });

  describe('Property Boundaries', () => {
    it('should set property boundaries', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      registerUser('SP_SURVEYOR', 'Surveyor', 'surveyor');
      const result = setBoundaries(1, 'SP_SURVEYOR', 'N-Bound', 'S-Bound', 'E-Bound', 'W-Bound', 2000);
      expect(result.ok).toBe(true);
      expect(mockContract.boundaries.get(1)).toBeDefined();
    });
  });

  describe('Property Transactions', () => {
    it('should initiate a property transaction', () => {
      registerProperty('SP_SELLER', 'TD-001', 1, 500, 100000, 1000);
      verifyProperty(1, mockContract.owner);
      const result = initiateTransaction(1, 'SP_SELLER', 'SP_BUYER', 120000, 2000);
      expect(result.ok).toBe(1);
      expect(mockContract.properties.get(1)?.status).toBe(3);
    });

    it('should reject transaction for unverified property', () => {
      registerProperty('SP_SELLER', 'TD-001', 1, 500, 100000, 1000);
      const result = initiateTransaction(1, 'SP_SELLER', 'SP_BUYER', 120000, 2000);
      expect(result.err).toBe(109);
    });

    it('should complete property transfer', () => {
      registerProperty('SP_SELLER', 'TD-001', 1, 500, 100000, 1000);
      verifyProperty(1, mockContract.owner);
      initiateTransaction(1, 'SP_SELLER', 'SP_BUYER', 120000, 2000);
      const result = completeTransfer(1, 'SP_BUYER', 3000);
      expect(result.ok).toBe(true);
      expect(mockContract.properties.get(1)?.owner).toBe('SP_BUYER');
      expect(mockContract.properties.get(1)?.status).toBe(2);
    });

    it('should cancel transaction', () => {
      registerProperty('SP_SELLER', 'TD-001', 1, 500, 100000, 1000);
      verifyProperty(1, mockContract.owner);
      initiateTransaction(1, 'SP_SELLER', 'SP_BUYER', 120000, 2000);
      const result = cancelTransaction(1, 'SP_SELLER');
      expect(result.ok).toBe(true);
      expect(mockContract.properties.get(1)?.status).toBe(1);
    });
  });

  describe('Disputes', () => {
    it('should file a property dispute', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      const result = fileDispute(1, 'SP_CLAIMANT', 'SP_OWNER1', 'Boundary issue', 2000);
      expect(result.ok).toBe(1);
      expect(mockContract.properties.get(1)?.status).toBe(4);
    });

    it('should resolve dispute by authorized official', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      registerUser('SP_JUDGE', 'Judge', 'government');
      fileDispute(1, 'SP_CLAIMANT', 'SP_OWNER1', 'Boundary issue', 2000);
      const result = resolveDispute(1, 'SP_JUDGE', 'SP_CLAIMANT', 3000);
      expect(result.ok).toBe(true);
      expect(mockContract.properties.get(1)?.owner).toBe('SP_CLAIMANT');
    });
  });

  describe('Mortgages', () => {
    it('should create a mortgage', () => {
      registerProperty('SP_BORROWER', 'TD-001', 1, 500, 100000, 1000);
      const result = createMortgage(1, 'SP_BORROWER', 'SP_BANK', 80000, 5, 2000, 240, 500);
      expect(result.ok).toBe(1);
      expect(mockContract.properties.get(1)?.status).toBe(5);
    });

    it('should pay mortgage installment', () => {
      registerProperty('SP_BORROWER', 'TD-001', 1, 500, 100000, 1000);
      createMortgage(1, 'SP_BORROWER', 'SP_BANK', 80000, 5, 2000, 240, 500);
      const result = payMortgage(1, 'SP_BORROWER', 5000);
      expect(result.ok).toBe(75000);
      expect(mockContract.mortgages.get(1)?.outstandingBalance).toBe(75000);
    });

    it('should reject mortgage for unavailable property', () => {
      registerProperty('SP_BORROWER', 'TD-001', 1, 500, 100000, 1000);
      fileDispute(1, 'SP_CLAIMANT', 'SP_BORROWER', 'Issue', 1500);
      const result = createMortgage(1, 'SP_BORROWER', 'SP_BANK', 80000, 5, 2000, 240, 500);
      expect(result.err).toBe(105);
    });
  });

  describe('Property Valuation', () => {
    it('should add property valuation', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      registerUser('SP_VALUER', 'Valuer', 'valuer');
      const result = addValuation(1, 'SP_VALUER', 110000, 2000);
      expect(result.ok).toBe(true);
      expect(mockContract.properties.get(1)?.marketValue).toBe(110000);
    });
  });

  describe('Tax Management', () => {
    it('should record property tax payment', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      const result = payPropertyTax(1, 'SP_OWNER1', 2024, 2000, 2500);
      expect(result.ok).toBe(true);
      expect(mockContract.properties.get(1)?.taxPaid).toBe(true);
    });

    it('should reject tax payment by non-owner', () => {
      registerProperty('SP_OWNER1', 'TD-001', 1, 500, 100000, 1000);
      const result = payPropertyTax(1, 'SP_OTHER', 2024, 2000, 2500);
      expect(result.err).toBe(102);
    });
  });
});