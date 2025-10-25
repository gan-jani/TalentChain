# TalentChain

A decentralized performance booking protocol with collaborative selection on the Stacks blockchain. TalentChain enables event organizers to create bookings, receive performer proposals, and select talent through a community-driven voting process.

## Overview

TalentChain is a smart contract platform built on Stacks that facilitates transparent and democratic talent booking for events. The protocol allows organizers to post booking opportunities, performers to submit proposals, and authorized stakeholders to vote on the best performer for each event.

## Features

- **Decentralized Booking Management**: Create and manage performance bookings on-chain with complete transparency
- **Performer Proposal System**: Artists can submit proposals with their bio, credentials, and proposed fees
- **Collaborative Selection**: Democratic voting system for choosing performers
- **Authorization Control**: Organizers can designate authorized voters for each booking
- **Budget Validation**: Automated checks to ensure proposals stay within budget constraints
- **Performer Profiles**: On-chain reputation tracking with performance history and ratings
- **Status Tracking**: Complete lifecycle management from booking creation to completion
- **Minimum Vote Requirements**: Configurable threshold to ensure sufficient community consensus

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

The TalentChain contract consists of the following core components:

#### Data Structures

**Bookings**
- booking-id (uint)
- organizer (principal)
- title (string-ascii 100)
- description (string-utf8 500)
- venue (string-ascii 100)
- event-date (uint)
- budget (uint)
- status (string-ascii 20)
- selected-performer (optional uint)
- created-at (uint)

**Performer Proposals**
- proposal-id (uint)
- booking-id (uint)
- performer (principal)
- performer-name (string-ascii 50)
- bio (string-utf8 300)
- proposed-fee (uint)
- votes (uint)
- status (string-ascii 20)
- created-at (uint)

**Performer Profiles**
- performer (principal)
- name (string-ascii 50)
- total-performances (uint)
- rating (uint)
- active (bool)

#### Booking Statuses

- `open`: Accepting proposals and votes
- `confirmed`: Performer selected
- `completed`: Event successfully completed
- `cancelled`: Booking cancelled

#### Proposal Statuses

- `pending`: Awaiting votes
- `accepted`: Selected as winning proposal

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TalentChain
```

2. Navigate to the contract directory:
```bash
cd TalentChain_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Booking

```clarity
(contract-call? .TalentChain create-booking
  "Summer Music Festival 2024"
  u"Looking for an experienced jazz band for our annual summer festival"
  "Downtown Amphitheater"
  u1719792000  ;; Event date (Unix timestamp)
  u50000000    ;; Budget in microSTX
)
```

### Submitting a Performer Proposal

```clarity
(contract-call? .TalentChain submit-proposal
  u0  ;; booking-id
  "The Jazz Collective"
  u"Professional 5-piece jazz ensemble with 10+ years experience. Featured at major festivals across the country."
  u45000000  ;; Proposed fee in microSTX
)
```

### Adding Authorized Voters

```clarity
(contract-call? .TalentChain add-authorized-voter
  u0  ;; booking-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; voter address
)
```

### Voting for a Proposal

```clarity
(contract-call? .TalentChain vote-for-proposal
  u0  ;; booking-id
  u0  ;; proposal-id
)
```

### Selecting the Winning Performer

```clarity
(contract-call? .TalentChain select-performer
  u0  ;; booking-id
  u0  ;; proposal-id (must have minimum required votes)
)
```

### Completing a Booking

```clarity
(contract-call? .TalentChain complete-booking
  u0  ;; booking-id
)
```

## Contract Functions Documentation

### Public Functions

#### create-booking
```clarity
(define-public (create-booking
  (title (string-ascii 100))
  (description (string-utf8 500))
  (venue (string-ascii 100))
  (event-date uint)
  (budget uint))
)
```
Creates a new booking opportunity. The caller becomes the organizer and is automatically authorized to vote.

**Parameters:**
- `title`: Event title
- `description`: Detailed event description
- `venue`: Location of the event
- `event-date`: Unix timestamp of the event
- `budget`: Maximum budget in microSTX

**Returns:** Booking ID

**Errors:**
- `err-invalid-amount`: Budget must be greater than 0

---

#### submit-proposal
```clarity
(define-public (submit-proposal
  (booking-id uint)
  (performer-name (string-ascii 50))
  (bio (string-utf8 300))
  (proposed-fee uint))
)
```
Submit a performer proposal for an open booking.

**Parameters:**
- `booking-id`: ID of the booking
- `performer-name`: Name of the performer/act
- `bio`: Performer biography and credentials
- `proposed-fee`: Requested compensation in microSTX

**Returns:** Proposal ID

**Errors:**
- `err-not-found`: Booking does not exist
- `err-booking-not-open`: Booking is not accepting proposals
- `err-invalid-amount`: Fee must be greater than 0 and within budget

---

#### add-authorized-voter
```clarity
(define-public (add-authorized-voter
  (booking-id uint)
  (voter principal))
)
```
Authorize a voter for a specific booking. Only callable by the booking organizer.

**Parameters:**
- `booking-id`: ID of the booking
- `voter`: Principal address of the voter

**Returns:** Boolean success

**Errors:**
- `err-not-found`: Booking does not exist
- `err-unauthorized`: Caller is not the organizer
- `err-invalid-status`: Booking is not open

---

#### vote-for-proposal
```clarity
(define-public (vote-for-proposal
  (booking-id uint)
  (proposal-id uint))
)
```
Cast a vote for a performer proposal. Caller must be an authorized voter.

**Parameters:**
- `booking-id`: ID of the booking
- `proposal-id`: ID of the proposal to vote for

**Returns:** Boolean success

**Errors:**
- `err-not-found`: Booking or proposal does not exist
- `err-unauthorized`: Caller is not authorized to vote
- `err-voting-closed`: Booking is no longer open
- `err-already-voted`: Caller has already voted for this proposal

---

#### select-performer
```clarity
(define-public (select-performer
  (booking-id uint)
  (proposal-id uint))
)
```
Select the winning performer for a booking. Only callable by the organizer. The proposal must have the minimum required votes.

**Parameters:**
- `booking-id`: ID of the booking
- `proposal-id`: ID of the winning proposal

**Returns:** Boolean success

**Errors:**
- `err-not-found`: Booking or proposal does not exist
- `err-unauthorized`: Caller is not the organizer
- `err-invalid-status`: Booking is not open
- `err-insufficient-votes`: Proposal does not have enough votes

---

#### complete-booking
```clarity
(define-public (complete-booking
  (booking-id uint))
)
```
Mark a booking as completed. Only callable by the organizer.

**Parameters:**
- `booking-id`: ID of the booking

**Returns:** Boolean success

**Errors:**
- `err-not-found`: Booking does not exist
- `err-unauthorized`: Caller is not the organizer
- `err-invalid-status`: Booking is not confirmed

---

#### cancel-booking
```clarity
(define-public (cancel-booking
  (booking-id uint))
)
```
Cancel a booking. Only callable by the organizer.

**Parameters:**
- `booking-id`: ID of the booking

**Returns:** Boolean success

**Errors:**
- `err-not-found`: Booking does not exist
- `err-unauthorized`: Caller is not the organizer
- `err-invalid-status`: Booking cannot be cancelled from current status

---

#### set-min-votes
```clarity
(define-public (set-min-votes
  (new-min uint))
)
```
Set the minimum number of votes required for proposal selection. Only callable by contract owner.

**Parameters:**
- `new-min`: New minimum vote threshold

**Returns:** Boolean success

**Errors:**
- `err-owner-only`: Caller is not the contract owner

---

### Read-Only Functions

#### get-booking
```clarity
(define-read-only (get-booking (booking-id uint)))
```
Retrieve booking details by ID.

---

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieve proposal details by ID.

---

#### get-performer
```clarity
(define-read-only (get-performer (performer principal)))
```
Retrieve performer profile information.

---

#### is-authorized-voter
```clarity
(define-read-only (is-authorized-voter (booking-id uint) (voter principal)))
```
Check if a principal is authorized to vote on a booking.

---

#### has-voted
```clarity
(define-read-only (has-voted (booking-id uint) (voter principal) (proposal-id uint)))
```
Check if a voter has already voted for a specific proposal.

---

#### get-min-votes-required
```clarity
(define-read-only (get-min-votes-required))
```
Get the current minimum votes required for proposal selection.

---

#### get-booking-count
```clarity
(define-read-only (get-booking-count))
```
Get the total number of bookings created.

---

#### get-proposal-count
```clarity
(define-read-only (get-proposal-count))
```
Get the total number of proposals submitted.

---

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .TalentChain get-booking-count)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer

## Security Notes

### Access Control

- **Organizer Privileges**: Only booking organizers can add voters, select performers, complete, or cancel their bookings
- **Voter Authorization**: Only explicitly authorized principals can vote on proposals
- **Contract Owner**: Only the contract deployer can modify minimum vote requirements
- **One Vote Per Proposal**: Each voter can only vote once per proposal to prevent vote manipulation

### Validation Checks

- Budget validation ensures proposals cannot exceed booking budgets
- Status checks prevent invalid state transitions
- Amount validations require positive values for budgets and fees
- Minimum vote threshold ensures community consensus before selection

### Best Practices

1. **Organizers should:**
   - Carefully vet and authorize trusted voters
   - Set realistic budgets for bookings
   - Verify proposal details before selection
   - Only select proposals with sufficient community support

2. **Performers should:**
   - Provide accurate and honest bio information
   - Submit reasonable fee proposals within budget
   - Build reputation through completed performances

3. **Voters should:**
   - Review all proposals thoroughly
   - Vote based on qualifications and fit
   - Participate responsibly in the selection process

### Known Limitations

- The contract does not handle payment escrow or automated fund transfers
- Voter authorization is centralized with the organizer
- No dispute resolution mechanism is currently implemented
- Proposal modifications are not supported after submission
- No time-based voting deadlines (managed off-chain)

### Audit Status

This contract has not been formally audited. Use at your own risk. For production deployments, a professional security audit is strongly recommended.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-unauthorized | Caller lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-status | Invalid status for requested operation |
| u105 | err-already-voted | Voter has already voted for this proposal |
| u106 | err-voting-closed | Voting period has ended |
| u107 | err-insufficient-votes | Proposal lacks minimum required votes |
| u108 | err-booking-not-open | Booking is not accepting proposals |
| u109 | err-invalid-amount | Invalid amount specified |

## License

This project is provided as-is for educational and commercial use.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions and support, please open an issue in the repository.
