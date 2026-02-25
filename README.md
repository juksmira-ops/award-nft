
AwardNFT is a blockchain-based immutable academic honors record system built on the Stacks blockchain using Clarity smart contracts. This system allows educational institutions to issue verifiable, non-transferable NFT certificates representing academic achievements, awards, and honors.

## Features

- **NFT-Based Awards**: Each academic award is represented as a unique NFT token
- **Immutable Records**: All awards are permanently recorded on the blockchain
- **Institutional Control**: Only authorized institutions can mint awards
- **Non-Transferable**: Awards are soul-bound to recipients and cannot be transferred
- **Metadata Storage**: Rich metadata including award type, date, description, and institution
- **Verification System**: Anyone can verify the authenticity of an award
- **Award Categories**: Support for multiple award types (Honor Roll, Dean's List, Scholarship, etc.)
- **Query Functions**: Comprehensive read functions to retrieve award information

## Contract Structure

The main contract `award-nft` includes:

### Data Storage
- NFT definitions and ownership tracking
- Institutional authority management
- Award metadata (type, recipient, date, description)
- Token counter and supply tracking

### Core Functions
- **mint-award**: Issue new academic awards to recipients
- **add-institution**: Register authorized institutions
- **remove-institution**: Revoke institutional authority
- **transfer**: Prevented to ensure non-transferability

### Read-Only Functions
- **get-award-metadata**: Retrieve complete award information
- **get-owner**: Get the recipient of a specific award
- **get-total-awards**: Total number of awards issued
- **is-authorized-institution**: Verify institutional authority
- **get-awards-by-recipient**: List all awards for a student

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

```bash
cd award-nft
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

Update the `Clarinet.toml` with your deployment settings and run:

```bash
clarinet deploy
```

## Usage Examples

### Adding an Institution
Institutions must be authorized before they can issue awards:

```clarity
(contract-call? .award-nft add-institution 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Minting an Award
Authorized institutions can mint awards:

```clarity
(contract-call? .award-nft mint-award 
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
  u1  ;; Award type: Honor Roll
  u20240315  ;; Date
  "Outstanding Academic Performance 2024")
```

### Verifying an Award
Anyone can verify award details:

```clarity
(contract-call? .award-nft get-award-metadata u1)
```

## Award Types

1. Honor Roll (1)
2. Dean's List (2)
3. Scholarship Recipient (3)
4. Academic Excellence (4)
5. Research Achievement (5)
6. Graduation Honor (6)
7. Perfect Attendance (7)
8. Leadership Award (8)
9. Community Service (9)
10. Special Recognition (10)

## Security Features

- **Immutability**: Awards cannot be altered or deleted once issued
- **Non-Transferable**: Awards remain with the original recipient
- **Authorization**: Only registered institutions can mint awards
- **Ownership Verification**: Built-in functions to verify award authenticity

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token Standard**: SIP-009 compatible NFT
- **Contract Size**: ~200+ lines
- **Gas Optimization**: Efficient data structures and minimal storage

## License

MIT License

## Contributing

Contributions are welcome! Please follow the standard contribution guidelines.

## Support

For issues and questions, please open an issue on the project repository.
