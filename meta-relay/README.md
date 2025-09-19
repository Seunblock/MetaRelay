# MetaRelay

A Gas Station Network smart contract that enables gasless transactions for users through trusted relayers.

## Overview

MetaRelay allows users to execute transactions without holding STX for gas fees. Users deposit credits and sign meta-transactions that registered relayers submit on their behalf.

## Key Features

- **Gasless Transactions**: Users don't need STX for gas fees
- **Credit System**: Pre-deposit STX credits for transaction costs
- **Trusted Relayers**: Registered relayers submit transactions and earn fees
- **Replay Protection**: Nonce-based security against replay attacks
- **Flexible Fees**: Configurable fees for different transaction types

## Usage

1. **Admin**: Register relayers using `register-relayer`
2. **Users**: Deposit credits with `deposit-credits` 
3. **Relayers**: Execute meta-transactions via `execute-meta-transaction`

## Core Functions

- `deposit-credits(amount)` - Add STX credits to your account
- `execute-meta-transaction(user, recipient, amount, tx-type, nonce, signature)` - Submit gasless transaction
- `get-user-credits(user)` - Check credit balance
- `get-relayer-info(relayer)` - View relayer statistics

## Security

- Nonce-based replay protection
- Signature verification for meta-transactions  
- Admin-controlled relayer registration
- Credit balance validation

Built for DeFi applications requiring smooth user onboarding without gas fee friction.