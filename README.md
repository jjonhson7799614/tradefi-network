
TradeFi Network is a decentralized community barter system built on Stacks blockchain using Clarity smart contracts. It enables peer-to-peer trading and tokenizes community barter, allowing users to list items, make offers, and complete trades in a trustless environment.

## Features

- **Item Listing**: Users can list items they want to trade with descriptions, categories, and desired exchange items
- **Trade Offers**: Community members can make offers on listed items
- **Trade Execution**: Secure on-chain trade completion with mutual agreement
- **Reputation System**: Track successful trades to build community trust
- **Trade History**: Complete audit trail of all trades
- **Item Categories**: Organized categorization for easy discovery
- **Status Management**: Clear item and trade status tracking

## Core Functionality

### For Traders
- List items for trade with detailed descriptions
- Browse available items in the network
- Make offers on items you're interested in
- Accept or reject incoming offers
- Build reputation through successful trades

### For the Community
- Transparent trade history
- Reputation-based trust system
- On-chain verification of all trades
- No intermediaries required

## Smart Contract Architecture

The system consists of a single main contract:

- **tradefi-core**: Handles all trading operations, item listings, offers, and reputation tracking

## Data Structures

- **Items**: Listed items with owner, description, category, and status
- **Trade Offers**: Offers made on items with offer details
- **User Profiles**: Trader reputation and statistics
- **Trade Records**: Complete history of executed trades

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testnet/mainnet deployment

### Installation

```bash
# Clone the repository
cd tradefi-network

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Usage

1. **List an Item**
   ```clarity
   (contract-call? .tradefi-core list-item "Vintage Guitar" "Musical Instruments" "Looking for analog synthesizer")
   ```

2. **Make an Offer**
   ```clarity
   (contract-call? .tradefi-core make-offer item-id "Roland Juno-106 Synthesizer")
   ```

3. **Accept Trade**
   ```clarity
   (contract-call? .tradefi-core accept-offer item-id offer-id)
   ```

## Development

### Running Tests
```bash
clarinet test
```

### Checking Contracts
```bash
clarinet check
```

### Console Testing
```bash
clarinet console
```

## Security Considerations

- All trades require explicit acceptance from both parties
- Items can only be modified by their owners
- Reputation cannot be manipulated
- All transactions are immutable and auditable

## Future Enhancements

- Multi-item bundle trades
- Escrow mechanism for complex trades
- Enhanced search and filtering
- Community ratings and reviews
- Geographic localization

## License

MIT License

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## Contact

Built with ❤️ for decentralized community commerce
