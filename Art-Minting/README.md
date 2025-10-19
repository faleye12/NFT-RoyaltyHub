# Digital Art NFT Rights Management Smart Contract

## Overview

This smart contract provides a comprehensive system for managing intellectual property rights and usage licensing for digital art collections on the Stacks blockchain. It enables artists to register their digital artworks, set royalty terms, and manage licensing agreements with buyers while maintaining verifiable ownership and usage rights.

## Features

- Artwork registration with metadata and content verification
- Multi-tier artwork classification system
- Gallery curator verification system
- Rights agreement management with customizable terms
- Automated royalty and commission payments
- Compliance verification tracking
- Transaction history recording
- System pause capability for emergency situations

## Contract Architecture

### Data Structures

#### Artworks Map
Stores comprehensive information about registered digital artworks including creator details, metadata, verification status, royalty settings, and listing status.

#### Rights Agreements Map
Manages licensing agreements between artwork creators and licensees with detailed terms, duration, fees, and compliance tracking.

#### Creator Verifications Map
Records verification activities by authorized curators including verification dates, status, notes, and validity periods.

#### Royalty Transactions Map
Maintains a complete audit trail of all financial transactions including rights fees and commission payments.

#### Gallery Curators Map
Stores authorized curators who can verify artworks and agreements.

## Constants

### Artwork Tiers
- TIER-COMMON: Level 1
- TIER-RARE: Level 2
- TIER-EPIC: Level 3
- TIER-LEGENDARY: Level 4

### Agreement Status
- AGREEMENT-STATUS-ACTIVE: Active agreement
- AGREEMENT-STATUS-SUSPENDED: Temporarily suspended
- AGREEMENT-STATUS-TERMINATED: Permanently terminated
- AGREEMENT-STATUS-ENDED: Naturally expired

### Verification Status
- VERIFICATION-PENDING: Awaiting verification
- VERIFICATION-APPROVED: Approved by curator
- VERIFICATION-DENIED: Verification denied

## Public Functions

### Administrative Functions

#### toggle-system-pause
Pauses or unpauses the entire system. Only callable by contract administrator.

Parameters:
- should-pause (bool): True to pause, false to unpause

Returns: (ok true) on success

#### add-gallery-curator
Authorizes a new gallery curator who can verify artworks and agreements.

Parameters:
- curator (principal): Address of the curator
- name (string-ascii 100): Curator's name

Returns: (ok true) on success

### Artwork Management

#### register-artwork
Registers a new digital artwork in the system.

Parameters:
- title (string-ascii 100): Artwork title
- metadata-uri (string-ascii 500): URI to artwork metadata
- content-hash (buff 32): Content hash for verification
- tier (uint): Rarity tier level
- base-royalty-fee (uint): Minimum fee for rights agreements
- commission-rate (uint): Commission rate in basis points (max 10000)

Returns: (ok artwork-id) on success

#### verify-artwork
Allows authorized curators to verify artwork authenticity.

Parameters:
- artwork-id (uint): ID of the artwork to verify
- verification-notes (string-ascii 300): Verification notes
- validity-duration (uint): Duration in blocks for verification validity

Returns: (ok true) on success

### Rights Agreement Management

#### request-rights-agreement
Creates a new rights agreement for using an artwork.

Parameters:
- artwork-id (uint): ID of the artwork
- agreement-duration-blocks (uint): Agreement duration in blocks
- usage-terms (string-ascii 200): Terms of usage
- payment-amount (uint): Payment amount in microSTX

Returns: (ok agreement-id) on success

#### pay-commission
Pays commission to the artwork creator based on sales volume.

Parameters:
- agreement-id (uint): ID of the agreement
- sales-volume (uint): Total sales volume in microSTX

Returns: (ok commission-amount) on success

#### verify-agreement-compliance
Verifies whether a licensee is complying with agreement terms.

Parameters:
- agreement-id (uint): ID of the agreement
- is-compliant (bool): Compliance status

Returns: (ok true) on success

#### modify-agreement-status
Updates the status of a rights agreement.

Parameters:
- agreement-id (uint): ID of the agreement
- new-status (uint): New status code

Returns: (ok true) on success

## Read-Only Functions

### fetch-artwork
Retrieves complete details of an artwork.

Parameters:
- artwork-id (uint): ID of the artwork

Returns: Optional artwork data

### fetch-agreement
Retrieves complete details of a rights agreement.

Parameters:
- agreement-id (uint): ID of the agreement

Returns: Optional agreement data

### is-agreement-active
Checks if an agreement is currently active and not expired.

Parameters:
- agreement-id (uint): ID of the agreement

Returns: Boolean indicating active status

### fetch-verification-record
Retrieves verification record for an artwork by a specific verifier.

Parameters:
- artwork-id (uint): ID of the artwork
- verifier (principal): Address of the verifier

Returns: Optional verification data

### is-verification-current
Checks if an agreement's verification is up to date.

Parameters:
- agreement-id (uint): ID of the agreement

Returns: Boolean indicating currency status

### calculate-commission
Calculates the commission amount for a given sales volume.

Parameters:
- agreement-id (uint): ID of the agreement
- sales-volume (uint): Sales volume in microSTX

Returns: (ok commission-amount) on success

### fetch-transaction-record
Retrieves details of a specific transaction.

Parameters:
- agreement-id (uint): ID of the agreement
- transaction-id (uint): ID of the transaction

Returns: Optional transaction data

### is-curator-authorized
Checks if a principal is an authorized curator.

Parameters:
- curator (principal): Address to check

Returns: Boolean indicating authorization status

### get-system-status
Returns current system status and statistics.

Returns: System status object containing pause state, counters, and admin address

## Error Codes

- ERR-CALLER-UNAUTHORIZED (100): Caller not authorized for this action
- ERR-ARTWORK-NOT-FOUND (101): Artwork does not exist
- ERR-RIGHTS-AGREEMENT-NOT-FOUND (102): Rights agreement does not exist
- ERR-AGREEMENT-TERM-EXPIRED (103): Agreement has expired
- ERR-INVALID-INPUT (104): Invalid input parameters
- ERR-INSUFFICIENT-FUNDS (105): Insufficient payment amount
- ERR-ARTWORK-ALREADY-REGISTERED (106): Artwork already registered
- ERR-AGREEMENT-ALREADY-EXISTS (107): Agreement already exists
- ERR-CREATOR-NOT-VERIFIED (108): Creator verification required
- ERR-INVALID-TIER-LEVEL (109): Invalid tier level specified
- ERR-TRANSFER-FAILED (110): STX transfer failed
- ERR-INVALID-COMMISSION-RATE (111): Commission rate exceeds maximum
- ERR-VERIFICATION-FAILED (112): Verification process failed
- ERR-INVALID-ADDRESS (113): Invalid principal address

## Validation Rules

### Input Constraints
- Title: 1-100 characters
- Metadata URI: 1-500 characters
- Verification notes: 1-300 characters
- Usage terms: 1-200 characters
- Curator name: 1-100 characters
- Commission rate: 0-10000 basis points (0-100%)
- Agreement period: 1-525600 blocks
- Verification period: 1-1051200 blocks

### Business Rules
- Only verified artworks can have rights agreements
- Payment must meet or exceed base royalty fee
- Only licensees can pay commissions
- Only licensors or curators can verify compliance
- Commission rate is set per artwork and locked in agreements

## Usage Example

### Registering an Artwork

```clarity
(contract-call? .nft-rights-management register-artwork
  "Sunset Dreams"
  "ipfs://QmX...abc"
  0x1234...
  u2
  u1000000
  u500)
```

### Creating a Rights Agreement

```clarity
(contract-call? .nft-rights-management request-rights-agreement
  u1
  u144000
  "Commercial use, attribution required"
  u1500000)
```

### Paying Commission

```clarity
(contract-call? .nft-rights-management pay-commission
  u1
  u5000000)
```

## Security Considerations

- All financial transactions are atomic and use built-in STX transfer
- Verification prevents unauthorized artwork listings
- Multiple authorization levels (admin, curator, creator, licensee)
- Input validation on all user-provided data
- Protection against zero address transactions
- System pause capability for emergency situations

## Deployment

Deploy this contract to the Stacks blockchain using Clarinet or the Stacks CLI. Ensure the deploying address is set as the ADMIN for administrative functions.