# Travel Review Incentives Smart Contract

A decentralized travel review platform built on the Stacks blockchain that incentivizes authentic reviews with STX token rewards.

## Overview

This smart contract enables travelers to submit verified reviews for venues and earn cryptocurrency rewards. Venue owners can register their establishments, verify legitimate reviews, and build trust through blockchain-based transparency.

## Key Features

### 🏨 Venue Management
- Register travel venues (hotels, restaurants, attractions)
- Track venue statistics (total reviews, average ratings)
- Toggle venue active/inactive status
- Owner-controlled verification system

### ⭐ Review System
- Submit reviews with 1-5 star ratings
- Minimum content length requirements (default: 20 characters)
- One review per user per venue (prevents spam)
- Automatic average rating calculations
- Immutable timestamp tracking

### 💰 Reward Mechanism
- Earn STX tokens for verified reviews
- Configurable reward amounts (default: 1 STX)
- Claim rewards after venue owner verification
- Protected against double-claiming
- Transparent reward tracking

### 📊 User Statistics
- Total reviews submitted
- Total rewards earned
- Verified review count
- Complete activity history

## Smart Contract Functions

### Public Functions

#### Venue Operations
```clarity
(register-venue (name (string-ascii 100)) (location (string-ascii 100)))
```
Register a new venue with name and location.

```clarity
(toggle-venue-status (venue-id uint))
```
Toggle venue active status (venue owner only).

#### Review Operations
```clarity
(submit-review (venue-id uint) (rating uint) (content (string-utf8 500)))
```
Submit a review with rating (1-5) and text content.

```clarity
(verify-review (review-id uint))
```
Verify a review as legitimate (venue owner only).

```clarity
(claim-reward (review-id uint))
```
Claim STX reward for verified review (reviewer only).

#### Administrative Operations
```clarity
(fund-contract (amount uint))
```
Add STX to contract for reward distribution.

```clarity
(set-reward-amount (amount uint))
```
Update reward amount per review (contract owner only).

```clarity
(set-min-review-length (length uint))
```
Update minimum review content length (contract owner only).

### Read-Only Functions

```clarity
(get-venue (venue-id uint))
(get-review (review-id uint))
(get-user-stats (user principal))
(get-user-venue-review (user principal) (venue-id uint))
(get-contract-balance)
(get-reward-amount)
(get-counters)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Unauthorized: owner-only function |
| u101 | err-not-found | Resource not found |
| u102 | err-already-reviewed | User already reviewed this venue |
| u103 | err-invalid-rating | Rating must be 1-5 |
| u104 | err-insufficient-funds | Contract has insufficient balance |
| u105 | err-already-verified | Review already verified |
| u106 | err-not-verified | Review not yet verified |
| u107 | err-invalid-length | Content length invalid |
| u108 | err-venue-exists | Venue already exists |
| u109 | err-invalid-amount | Invalid amount value |
| u110 | err-invalid-id | Invalid ID reference |

## Usage Example

### 1. Register a Venue
```clarity
(contract-call? .travel-review register-venue "Grand Hotel" "New York, USA")
;; Returns: (ok u1) - venue ID
```

### 2. Submit a Review
```clarity
(contract-call? .travel-review submit-review u1 u5 
  u"Amazing stay! The service was exceptional and the location perfect.")
;; Returns: (ok u1) - review ID
```

### 3. Verify Review (Venue Owner)
```clarity
(contract-call? .travel-review verify-review u1)
;; Returns: (ok true)
```

### 4. Claim Reward
```clarity
(contract-call? .travel-review claim-reward u1)
;; Returns: (ok u1000000) - reward amount in microstacks
```

## Security Features

- **Input Validation**: All inputs validated for range and format
- **Overflow Protection**: Mathematical operations checked for overflow
- **Access Control**: Owner-only functions protected
- **Double-Spend Prevention**: Reviews can't be claimed twice
- **Duplicate Prevention**: One review per user per venue
- **Balance Verification**: Ensures sufficient funds before transfers

## Configuration

Default settings (modifiable by contract owner):
- **Reward per review**: 1,000,000 microstacks (1 STX)
- **Minimum review length**: 20 characters
- **Rating range**: 1-5 stars
- **Max review content**: 500 characters

## Development

### Prerequisites
- Clarity CLI tools
- Stacks blockchain node
- STX tokens for testing

### Testing
```bash
clarity-cli check travel-review.clar
clarity-cli test travel-review-test.clar
```

### Deployment
```bash
stx deploy_contract travel-review.clar
```

## Use Cases

- **Hotels & Accommodations**: Build trust with verified guest reviews
- **Restaurants**: Incentivize detailed dining experiences
- **Tourist Attractions**: Gather authentic visitor feedback
- **Travel Services**: Reward customers for quality reviews
- **Local Businesses**: Compete transparently on quality

## Roadmap

- [ ] Multi-language support for reviews
- [ ] Photo upload integration (IPFS)
- [ ] Reputation scoring system
- [ ] Review moderation features
- [ ] Business analytics dashboard
- [ ] NFT badges for top reviewers

