
CareChain is a transparent blockchain-based orphanage funding system built on the Stacks blockchain using Clarity smart contracts. The platform enables donors to contribute funds to orphanages while providing complete transparency and traceability of how their donations are used and what impact they create.

## 🎯 Core Features

### For Donors
- **Transparent Donations**: Make donations with full visibility into fund usage
- **Impact Tracking**: See exactly how your donation helped children
- **Verification System**: Verify orphanage legitimacy and fund allocation
- **Donation History**: Track all your contributions and their outcomes

### For Orphanages
- **Fund Management**: Receive and manage donations transparently
- **Impact Reporting**: Report on how funds were used and children helped
- **Verification Status**: Gain verified status to build donor trust
- **Resource Allocation**: Track and report resource distribution

### Key Benefits
- **100% Transparency**: All transactions and fund usage recorded on-chain
- **Direct Impact**: Connect donors directly with the children they help
- **Fraud Prevention**: Verification system prevents misuse of funds
- **Global Reach**: Support orphanages worldwide through blockchain technology

## 🏗️ System Architecture

The CareChain system consists of a single comprehensive smart contract that manages:

1. **Orphanage Registration & Verification**
2. **Donor Management & Contributions**
3. **Fund Allocation & Tracking**
4. **Impact Reporting & Verification**
5. **Transparency & Audit Trail**

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js and npm
- Stacks wallet for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd carechain
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## 📋 Smart Contract Functions

### Core Operations
- `register-orphanage`: Register a new orphanage
- `verify-orphanage`: Verify orphanage legitimacy (admin only)
- `donate`: Make a donation to an orphanage
- `allocate-funds`: Allocate donated funds to specific needs
- `report-impact`: Report on how funds were used
- `verify-impact`: Verify impact reports

### Query Functions
- `get-orphanage-info`: Retrieve orphanage details
- `get-donor-history`: Get donor's contribution history
- `get-fund-allocation`: Check fund allocation status
- `get-impact-report`: View impact reports
- `get-total-donations`: Get total donations received

## 🔒 Security Features

- **Multi-signature verification** for large fund allocations
- **Time-locked withdrawals** to prevent rapid fund drainage
- **Verification requirements** before orphanages can receive funds
- **Impact reporting mandates** for continued funding eligibility
- **Transparent audit trail** for all transactions

## 🌍 Impact Tracking

CareChain tracks various impact metrics:
- Children fed and housed
- Educational resources provided
- Medical care administered
- Infrastructure improvements
- Long-term child development outcomes

## 🤝 Contributing

We welcome contributions to improve CareChain! Please read our contributing guidelines and submit pull requests for review.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 📞 Support

For support and questions:
- Create an issue on GitHub
- Join our community discussions
- Contact the development team

---

**Together, we can create a more transparent and effective way to support orphaned children worldwide.** 🌟