# Design Battle Royale 🎨⚔️

A decentralized graphic design contest platform built on the Stacks blockchain using Clarity smart contracts. This platform enables communities to host design competitions with transparent voting and automated prize distribution.

## Overview

Design Battle Royale allows anyone to create design contests, accept submissions from designers, enable community voting, and automatically distribute prizes to winners - all powered by blockchain technology for complete transparency and trustlessness.

## Features

- **🏆 Create Contests**: Anyone can launch a design competition with custom prizes
- **🎨 Submit Designs**: Designers submit their work via URL (IPFS, Arweave, etc.)
- **🗳️ Community Voting**: Democratic voting system where each participant gets one vote
- **💰 Automated Prizes**: Smart contract holds and distributes prizes automatically
- **⏰ Time-Locked**: Contests have defined start and end blocks for fairness
- **🔒 Secure**: Built-in protections against double voting and duplicate submissions
- **📊 Transparent**: All votes and submissions are publicly verifiable on-chain

## Smart Contract Functions

### Public Functions

#### `create-contest`
Create a new design contest.

**Parameters:**
- `title` (string-ascii 100): Contest title
- `description` (string-ascii 500): Contest description and rules
- `duration-blocks` (uint): How many blocks the contest will run
- `prize-amount` (uint): Prize pool in microSTX (1 STX = 1,000,000 microSTX)

**Returns:** Contest ID (uint)

**Example:**
```clarity
(contract-call? .design-battle-royale create-contest 
    "Logo Design Challenge" 
    "Design a modern logo for our crypto project. Must be original and in vector format."
    u1440 ;; ~10 days (144 blocks/day average)
    u1000000000 ;; 1000 STX
)
```

#### `submit-design`
Submit a design to an active contest.

**Parameters:**
- `contest-id` (uint): The contest ID
- `design-url` (string-ascii 256): URL to your design (IPFS/Arweave recommended)

**Returns:** Success boolean

**Example:**
```clarity
(contract-call? .design-battle-royale submit-design 
    u1 
    "ipfs://QmX7Y8Z9..."
)
```

#### `vote-for-design`
Vote for your favorite design in a contest.

**Parameters:**
- `contest-id` (uint): The contest ID
- `designer` (principal): Address of the designer you're voting for

**Returns:** Success boolean

**Example:**
```clarity
(contract-call? .design-battle-royale vote-for-design 
    u1 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

#### `finalize-contest`
Mark a contest as ended (callable by anyone after end block).

**Parameters:**
- `contest-id` (uint): The contest ID

**Returns:** Success boolean

#### `declare-winner`
Declare the winner and distribute the prize (only contest creator or contract owner).

**Parameters:**
- `contest-id` (uint): The contest ID
- `winner` (principal): Address of the winning designer

**Returns:** Success boolean

### Read-Only Functions

#### `get-contest`
Get details about a contest.

**Parameters:**
- `contest-id` (uint): The contest ID

**Returns:** Contest data or none

#### `get-submission`
Get a designer's submission for a contest.

**Parameters:**
- `contest-id` (uint): The contest ID
- `designer` (principal): Designer's address

**Returns:** Submission data or none

#### `has-voted`
Check if an address has voted in a contest.

**Parameters:**
- `contest-id` (uint): The contest ID
- `voter` (principal): Voter's address

**Returns:** Boolean

#### `get-vote`
Get who an address voted for in a contest.

**Parameters:**
- `contest-id` (uint): The contest ID
- `voter` (principal): Voter's address

**Returns:** Designer's address or none

#### `has-submitted`
Check if a designer has submitted to a contest.

**Parameters:**
- `contest-id` (uint): The contest ID
- `designer` (principal): Designer's address

**Returns:** Boolean

#### `get-current-contest-id`
Get the latest contest ID.

**Returns:** Current contest nonce (uint)

## Contest Lifecycle

1. **Creation**: Someone creates a contest and deposits the prize pool
2. **Submission Period**: Designers submit their work during the active period
3. **Voting Period**: Community votes for their favorite designs (same timeframe as submission)
4. **Contest End**: After the end block, no more submissions or votes accepted
5. **Finalization**: Anyone can call `finalize-contest` to mark it as ended
6. **Winner Declaration**: Contest creator declares the winner
7. **Prize Distribution**: Smart contract automatically sends prize to winner

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Only contest creator or contract owner can perform this action |
| u101 | `err-contest-not-found` | Contest ID does not exist |
| u102 | `err-contest-not-active` | Contest is not in active period |
| u103 | `err-already-submitted` | Designer has already submitted to this contest |
| u104 | `err-not-submitted` | No submission found for this designer |
| u105 | `err-already-voted` | Voter has already voted in this contest |
| u106 | `err-contest-ended` | Contest has already ended or been finalized |
| u107 | `err-contest-not-ended` | Contest has not reached end block yet |
| u108 | `err-insufficient-funds` | Not enough STX for operation |
| u109 | `err-no-submissions` | Contest has no submissions |
| u110 | `err-invalid-url` | Design URL cannot be empty |

## Security Considerations

### Built-in Protections
- ✅ One submission per designer per contest
- ✅ One vote per address per contest
- ✅ Time-locked voting periods
- ✅ Prize funds held in contract escrow
- ✅ Only creator/owner can declare winner
- ✅ Winner must have submitted a design
- ✅ Contest must be finalized before declaring winner

### Best Practices
- Use IPFS or Arweave for design storage to ensure permanence
- Clearly define contest rules in the description
- Set reasonable contest durations (typically 1-4 weeks)
- Verify submissions before declaring a winner
- Consider implementing off-chain mechanisms for dispute resolution

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd design-battle-royale
```

2. Check the contract:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Testing

Run the included test suite:
```bash
npm install
npm test
```

## Deployment

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`
2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure mainnet deployment settings
3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Example Use Cases

### 1. NFT Collection Art Contest
Create a contest for your upcoming NFT collection artwork with the community voting on their favorite designs.

### 2. Marketing Campaign Graphics
Host a contest for social media graphics, banners, or promotional materials.

### 3. Logo Design Competition
Run a logo design contest for your project or DAO with transparent community voting.

### 4. Recurring Design Challenges
Create weekly or monthly design challenges to engage your community.

## Future Enhancements

Potential improvements for future versions:
- Multi-winner support (1st, 2nd, 3rd place)
- Weighted voting based on token holdings
- Submission fees with profit sharing
- NFT minting for winning designs
- Category-based contests
- Anonymous submissions until voting ends
- Jury panel in addition to community voting

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.
