A Clarity smart contract that creates a decentralized marketplace for tokenizing and renting GPU computing resources on the Stacks blockchain.

## 🎯 Overview

GPUFi enables GPU owners to list their hardware for rent and allows users to rent GPU compute time using STX tokens. The platform implements an escrow system, reputation tracking, and automatic fee distribution to create a trustless marketplace for computational resources.

## ✨ Core Features

### For GPU Providers
- **GPU Registration**: List GPUs with specifications (model, compute units, memory, hourly pricing)
- **Availability Management**: Toggle GPU availability on/off
- **Dynamic Pricing**: Update rental prices in real-time
- **Earnings Tracking**: Monitor total earnings and reputation scores
- **Rental Management**: End active rentals when needed

### For GPU Renters
- **Browse Marketplace**: View available GPUs with ratings and specifications
- **Secure Payments**: Deposit funds into escrow for rentals
- **Flexible Rentals**: Rent GPUs for custom durations (hourly basis)
- **Rating System**: Rate GPUs after rental completion
- **Rental History**: Track all past rentals

### Platform Features
- **Escrow System**: Secure fund management during rentals
- **Fee Collection**: Automatic platform fee deduction (default 2.5%)
- **Reputation System**: GPU ratings based on user feedback
- **Provider Statistics**: Track provider performance and verification status

## 🏗️ Smart Contract Architecture

### Data Structures

#### GPU Registry
```clarity
{
  gpu-id: uint,
  owner: principal,
  model: string-ascii,
  compute-units: uint,
  memory-gb: uint,
  price-per-hour: uint,
  is-available: bool,
  total-hours-rented: uint,
  rating: uint,
  total-ratings: uint
}
```

#### Rental Records
```clarity
{
  rental-id: uint,
  renter: principal,
  gpu-id: uint,
  start-block: uint,
  duration-hours: uint,
  total-cost: uint,
  is-active: bool
}
```

#### User Balances (Escrow)
```clarity
{
  user: principal,
  balance: uint
}
```

### Key Functions

#### Public Functions
- `register-gpu` - Register a new GPU for rental
- `update-gpu-availability` - Toggle GPU availability
- `update-gpu-price` - Update GPU rental pricing
- `deposit-funds` - Deposit STX into escrow
- `withdraw-funds` - Withdraw STX from escrow
- `rent-gpu` - Rent a GPU for specified duration
- `end-rental` - End an active rental
- `rate-gpu` - Rate a GPU after rental completion

#### Read-Only Functions
- `get-gpu` - Get GPU information
- `get-rental` - Get rental details
- `get-user-balance` - Check user escrow balance
- `get-provider-stats` - View provider statistics
- `get-total-platform-fees` - View total platform fees collected

#### Admin Functions
- `update-platform-fee` - Adjust platform fee percentage
- `withdraw-platform-fees` - Withdraw collected platform fees

## 🚀 Getting Started

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet)
- [Node.js](https://nodejs.org/) (for testing)

### Installation

1. Clone and navigate to project:
```bash
cd gpufi-marketplace
```

2. Check contract syntax:
```bash
clarinet check
```

3. Install dependencies for testing:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

### Usage Examples

#### Register a GPU
```clarity
(contract-call? .gpu-marketplace register-gpu "NVIDIA RTX 4090" u10752 u24 u50)
```

#### Rent a GPU
```clarity
;; First deposit funds
(contract-call? .gpu-marketplace deposit-funds u1000)

;; Then rent GPU for 8 hours
(contract-call? .gpu-marketplace rent-gpu u1 u8)
```

#### Rate a GPU
```clarity
;; Rate GPU 5 stars after rental completion
(contract-call? .gpu-marketplace rate-gpu u1 u5)
```

## 💰 Economics

### Fee Structure
- **Platform Fee**: 2.5% of rental cost (adjustable by admin)
- **Provider Payment**: 97.5% of rental cost goes to GPU owner
- **Escrow System**: Users deposit funds before renting

### Pricing Model
- GPU owners set hourly rates in microSTX
- Total cost = hourly_rate × duration_hours
- Automatic fee distribution upon rental

## 🛡️ Security Features

- **Access Control**: Function-level authorization checks
- **Input Validation**: Comprehensive parameter validation
- **Escrow Protection**: Secure fund management
- **Rental State Management**: Prevents double-spending and unauthorized access

## 📊 Contract Statistics

- **430+ Lines of Code**: Comprehensive implementation
- **11 Error Codes**: Detailed error handling
- **13 Public Functions**: Full marketplace functionality
- **6 Read-Only Functions**: Data access methods
- **Multiple Data Maps**: Efficient data organization

## 🔧 Configuration

### Platform Settings
- Default platform fee: 2.5%
- Maximum platform fee: 10%
- Rating system: 1-5 stars
- Minimum rental duration: 1 hour

### Error Codes
- `u100`: Owner only access
- `u101`: Not found
- `u102`: Unauthorized access
- `u103`: Invalid amount
- `u104`: Insufficient funds
- `u105`: GPU not available
- `u106`: Rental not active
- `u107`: Rental expired
- `u108`: Already exists
- `u109`: Invalid duration
- `u110`: Invalid specifications

## 🎯 Future Enhancements

- Integration with real STX transfers
- Advanced reputation algorithms
- Multi-token support
- Batch rental operations
- Automated dispute resolution
- Geographic GPU distribution tracking

## 📄 License

This project is part of the GPUFi ecosystem, designed for educational and demonstration purposes on the Stacks blockchain.

---

**Note**: This is a demonstration contract. In production, additional security audits and real STX token integration would be required.