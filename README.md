## Overview

TutorX is a decentralized tutor marketplace built on the Stacks blockchain using Clarity smart contracts. The platform enables students to hire tutors with verified records, ensuring transparency, trust, and immutability of tutor credentials and session history.

## Features

### Tutor Management
- **Tutor Registration**: Tutors can register with their profile information, hourly rate, and subject expertise
- **Verification System**: Admin-managed verification for tutor credentials
- **Profile Management**: Update rates, status, and profile information
- **Rating System**: Students can rate tutors after completed sessions

### Session Management
- **Session Booking**: Students can book tutors for specific subjects and durations
- **Payment Handling**: Secure STX token payments held in escrow
- **Session Completion**: Verified completion by both parties
- **Dispute Resolution**: Admin intervention for disputed sessions
- **Cancellation Policy**: Pre-session cancellation with refund mechanism

### Review System
- **Post-Session Reviews**: Students leave ratings and feedback
- **Immutable Records**: All reviews stored permanently on-chain
- **Tutor Statistics**: Average ratings and total sessions tracked

## Smart Contract Functions

### Public Functions

#### Tutor Operations
- `register-tutor`: Register as a tutor with profile and rate
- `update-tutor-rate`: Update hourly rate
- `update-tutor-status`: Activate/deactivate availability
- `verify-tutor`: Admin verification of tutor credentials

#### Session Operations
- `book-session`: Book a tutor session with payment
- `complete-session`: Mark session as completed (tutor)
- `confirm-completion`: Student confirms and releases payment
- `cancel-session`: Cancel session before start
- `dispute-session`: Raise dispute for admin resolution
- `resolve-dispute`: Admin resolves disputed sessions

#### Review Operations
- `submit-review`: Submit rating and feedback after session

### Read-Only Functions
- `get-tutor`: Retrieve tutor profile and statistics
- `get-session`: Get session details
- `get-review`: Fetch review information
- `get-tutor-sessions`: List tutor's session history
- `get-student-sessions`: List student's session history
- `is-tutor-verified`: Check tutor verification status

## Data Structures

### Tutor Profile
- Principal address
- Hourly rate (in microSTX)
- Subject expertise
- Active status
- Verification status
- Total sessions
- Average rating

### Session Record
- Session ID
- Tutor and student principals
- Subject and duration
- Payment amount
- Status (pending, active, completed, cancelled, disputed)
- Timestamps

### Review Record
- Review ID
- Session reference
- Rating (1-5)
- Feedback text
- Timestamp

## Usage

### For Tutors
1. Register with `register-tutor` providing rate and subject
2. Wait for admin verification
3. Receive bookings from students
4. Complete sessions and mark as done
5. Build reputation through ratings

### For Students
1. Browse verified tutors
2. Book sessions using `book-session` with payment
3. Attend session
4. Confirm completion to release payment
5. Submit review and rating

### For Admins
- Verify new tutors with `verify-tutor`
- Resolve disputes with `resolve-dispute`
- Monitor platform integrity

## Security Features

- **Escrow System**: Payments locked until session completion
- **Dual Confirmation**: Both parties must confirm completion
- **Dispute Mechanism**: Admin resolution for conflicts
- **Verification Layer**: Admin-approved tutors only
- **Immutable Records**: All transactions and reviews on-chain

## Installation

```bash
# Clone the project
git clone <repository-url>

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Configuration

Project configuration is managed in `Clarinet.toml`. Contract deployment settings for different networks are in the `settings/` directory.

## Development

```bash
# Create new contract
clarinet contract new <name>

# Check syntax
clarinet check

# Run console
clarinet console
```

## License

MIT License

## Contributing

Contributions welcome! Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions or support, please open an issue in the repository.
