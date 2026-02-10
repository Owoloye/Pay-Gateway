# Merchant Payment Gateway

Decentralized merchant payment gateway enabling businesses to accept cryptocurrency payments through QR-encoded transaction requests with on-chain settlement and comprehensive transaction tracking.

## Overview

This Clarity smart contract provides a complete infrastructure for merchants to accept cryptocurrency payments on the Stacks blockchain. The system enables businesses to register as merchants, generate payment requests, and settle transactions directly on-chain with full transparency and auditability.

## Features

- Merchant registration and management
- QR-encoded payment request generation
- On-chain payment settlement
- Comprehensive transaction tracking
- Active merchant status management
- Payment history auditing

## Contract Architecture

### Data Structures

**merchant-registry**
- `merchant-id`: Unique identifier for the merchant
- `business-name`: UTF-8 encoded business name (max 100 characters)
- `wallet-address`: Principal address of the merchant
- `active-status`: Boolean indicating merchant account status
- `registered-at-block`: Block height at registration

**payment-ledger**
- `payment-id`: Unique identifier for the payment
- `merchant-id`: Associated merchant identifier
- `amount-requested`: Payment amount in smallest token unit
- `payment-currency`: Currency symbol (max 10 ASCII characters)
- `settlement-status`: Current status of the payment
- `created-at-block`: Block height when payment was created
- `recipient-wallet`: Merchant's receiving wallet address

## Public Functions

### create-merchant-account

Registers a new merchant account in the system.

**Parameters:**
- `business-name` (string-utf8 100): Name of the business

**Returns:**
- `merchant-id`: Unique merchant identifier
- `wallet-address`: Registered wallet address

**Validations:**
- Business name must not be empty

**Example:**
```clarity
(contract-call? .merchant-payment-gateway create-merchant-account u"Acme Corporation")
```

### generate-qr-payment-request

Creates a payment request that can be encoded into a QR code for customer scanning.

**Parameters:**
- `merchant-id` (uint): Merchant's unique identifier
- `payment-amount` (uint): Amount to be paid
- `currency-symbol` (string-ascii 10): Currency identifier

**Returns:**
- `payment-id`: Unique payment request identifier
- `merchant-id`: Associated merchant
- `merchant-wallet`: Recipient wallet address
- `amount`: Payment amount
- `token-type`: Currency symbol

**Validations:**
- Merchant ID must be greater than 0
- Merchant must be active
- Payment amount must be greater than 0
- Currency symbol must not be empty

**Example:**
```clarity
(contract-call? .merchant-payment-gateway generate-qr-payment-request u1 u1000000 "STX")
```

### settle-qr-payment

Executes the payment settlement by transferring funds from customer to merchant.

**Parameters:**
- `payment-id` (uint): Payment request identifier
- `currency-symbol` (string-ascii 10): Currency being transferred

**Returns:**
- `true` on successful settlement

**Validations:**
- Payment ID must be greater than 0
- Currency symbol must match the payment request
- Sufficient balance must be available for transfer
- Currently supports STX token only

**Example:**
```clarity
(contract-call? .merchant-payment-gateway settle-qr-payment u1 "STX")
```

## Read-Only Functions

### fetch-merchant-payment-history

Validates merchant existence for payment history queries.

**Parameters:**
- `merchant-id` (uint): Merchant's unique identifier

**Returns:**
- Merchant ID if merchant exists

**Example:**
```clarity
(contract-call? .merchant-payment-gateway fetch-merchant-payment-history u1)
```

### fetch-merchant-profile

Retrieves complete merchant registration details.

**Parameters:**
- `merchant-id` (uint): Merchant's unique identifier

**Returns:**
- Complete merchant record or none

**Example:**
```clarity
(contract-call? .merchant-payment-gateway fetch-merchant-profile u1)
```

### fetch-payment-record

Retrieves complete payment transaction details.

**Parameters:**
- `payment-id` (uint): Payment request identifier

**Returns:**
- Complete payment record or none

**Example:**
```clarity
(contract-call? .merchant-payment-gateway fetch-payment-record u1)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Unauthorized access attempt |
| u101 | ERR-MERCHANT-NOT-FOUND | Merchant account not found or inactive |
| u102 | ERR-INVALID-PAYMENT-REQUEST | Invalid payment request parameters |
| u103 | ERR-PAYMENT-TRANSFER-FAILED | Payment transfer failed |
| u104 | ERR-INVALID-BUSINESS-NAME | Empty or invalid business name |
| u105 | ERR-INVALID-AMOUNT | Payment amount must be greater than zero |
| u106 | ERR-INVALID-CURRENCY | Empty or invalid currency symbol |
| u107 | ERR-INVALID-MERCHANT-ID | Merchant ID must be greater than zero |
| u108 | ERR-INVALID-PAYMENT-ID | Payment ID must be greater than zero |

## Workflow

### Merchant Registration
1. Business calls `create-merchant-account` with their business name
2. System generates unique merchant ID and registers wallet address
3. Merchant account is set to active status

### Payment Processing
1. Merchant generates payment request using `generate-qr-payment-request`
2. System creates payment record with pending status
3. Payment details are encoded in QR code for customer
4. Customer scans QR code and calls `settle-qr-payment`
5. System validates payment parameters and executes transfer
6. Payment status updates to completed upon successful settlement

### Payment Tracking
1. Merchants can query their profile using `fetch-merchant-profile`
2. Payment records are retrievable via `fetch-payment-record`
3. Payment history validation available through `fetch-merchant-payment-history`