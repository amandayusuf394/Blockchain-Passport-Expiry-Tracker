# 🛂 Blockchain Passport Expiry Tracker

A Clarity smart contract that provides immutable tracking of passport expiry dates on the Stacks blockchain. Never miss a passport renewal again! ✈️

## 🌟 Features

- 📋 **Register Passports**: Store passport details immutably on-chain
- ⏰ **Expiry Tracking**: Check if passports are expired or days until expiry
- 🔄 **Renewal Management**: Update passport expiry dates when renewed
- 🔒 **Secure Storage**: Immutable records with proper access controls
- 📊 **Multi-Passport Support**: Track up to 5 passports per user
- 🚨 **Status Management**: Mark passports as lost or expired

## 🚀 Quick Start

### Contract Functions

#### Read-Only Functions

- `get-passport(owner, passport-number)` - Retrieve passport details
- `is-passport-expired(owner, passport-number)` - Check if passport is expired
- `get-passport-status(owner, passport-number)` - Get current passport status
- `get-user-passports(owner)` - List all passport numbers for a user
- `get-days-until-expiry(owner, passport-number)` - Calculate days until expiry
- `get-total-passports()` - Get total registered passports

#### Public Functions

- `register-passport(passport-number, country, issue-date, expiry-date)` - Register new passport
- `update-passport-expiry(passport-number, new-expiry-date)` - Update expiry date
- `renew-passport(passport-number, new-issue-date, new-expiry-date)` - Renew passport
- `mark-passport-lost(passport-number)` - Mark passport as lost
- `advance-time(blocks)` - Advance internal timer (for testing)

## 💡 Usage Examples

### Register a New Passport
```clarity
(contract-call? .passport-tracker register-passport 
    "AB1234567" 
    "USA" 
    u1000 
    u2000)
```

### Check if Passport is Expired
```clarity
(contract-call? .passport-tracker is-passport-expired 
    'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE 
    "AB1234567")
```

### Get Days Until Expiry
```clarity
(contract-call? .passport-tracker get-days-until-expiry 
    'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE 
    "AB1234567")
```

### Renew Your Passport
```clarity
(contract-call? .passport-tracker renew-passport 
    "AB1234567" 
    u2001 
    u3001)
```

## 🏗️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity language

### Setup
```bash
git clone https://github.com/your-username/Blockchain-Passport-Expiry-Tracker.git
cd Blockchain-Passport-Expiry-Tracker
clarinet console
```

### Testing
```bash
clarinet test
```

### Deploy
```bash
clarinet deploy --network testnet
```

## 📖 Contract Details

### Data Structures
- **Passports Map**: Stores passport details with owner and passport number as key
- **User Passports Map**: Maps users to their passport numbers (max 5)
- **Total Passports**: Counter for total registered passports

### Error Codes
- `u100` - Unauthorized access
- `u101` - Passport not found
- `u102` - Invalid expiry date
- `u103` - Passport already exists
- `u104` - Invalid passport number

### Block Height Logic
The contract uses an internal block counter to simulate time progression and calculate expiry status. Use the `advance-time` function to simulate passage of time for testing purposes.

## 🛡️ Security Features

- ✅ Only passport owners can update their records
- ✅ Expiry dates must be in the future
- ✅ Immutable historical records
- ✅ Input validation for all parameters
- ✅ Protection against duplicate registrations

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙋‍♂️ Support

If you have any questions or need help, please open an issue or reach out to the community.

---

Made with ❤️ for the Stacks ecosystem
