# 🏛️ DAO System — 3-Contract Architecture (Core • Governance Token • Treasury)

A fully on-chain **DAO (Decentralized Autonomous Organization)** built with three interconnected smart contracts.  

This system allows decentralized proposal creation, voting, delegation, and treasury execution, all governed by token-based voting power.

Designed to be clean and  modular ✨

---

# 🌐 Architecture Overview

| Contract | Purpose |
|---------|----------|
| **DaoCore** | Manages proposals, voting, quorum, governance rules. |
| **DaoGovernanceToken** | ERC20-based voting token with mint/burn + delegation. |
| **DaoTreasury** | Safely stores ETH/tokens and executes approved proposals. |

---

# 📘 DaoCore — Governance Brain

Handles **proposal lifecycle**, voting, and governance configuration.

### **Core Features**
- Create proposals.
- Vote *for* or *against* proposals.
- Only proposals reaching **quorum** + **majority** can be executed.
- Owner can adjust governance rules:
  - `proposalThreshold`
  - `votingPeriod`
  - `quorumVotes`

### **Key Functions**

| Function | Description |
|----------|-------------|
| `createProposal(...)` | Create proposal to transfer ETH/tokens. |
| `voteProposal(id, support)` | Vote for or against. |
| `executeProposal(id)` | Executes approved proposal through Treasury. |
| `discardProposal(id)` | Cancels a proposal. |
| `getProposal(id)` | Returns full proposal details. |
| `userHasVoted / userVotedFor` | Check voting participation. |

---

# 🗳️ DaoGovernanceToken — Voting Power

ERC20-style token used for governance. Supports **minting**, **burning**, and **delegation**.

### **Core Features**
- Users build voting power based on token balance.
- Users can **delegate** votes to other participants.
- Tracks:
  - Who delegated
  - To whom
  - How many votes

### **Key Functions**

| Function | Description |
|----------|-------------|
| `getVotingPower(user)` | Returns user voting power including delegations. |
| `mintTokens(amount)` | Owner mints new voting tokens. |
| `burnTokens(amount)` | Burn tokens from sender. |
| `delegateVotes(to, amount)` | Delegate voting power. |
| `undelegateVotes(to, amount)` | Revoke delegation. |

---

# 💰 DaoTreasury — Secure Funds Vault

Holds the DAO’s **ETH and ERC20 tokens**, only allowing withdrawals approved through governance.

### **Core Features**
- Receives ETH (via `receive()` and `addEth()`).
- Accepts ERC20 deposits.
- Executes proposals after DaoCore approval.
- Records:
  - Approved proposals
  - Executed proposals

### **Key Functions**

| Function | Description |
|----------|-------------|
| `approveProposal(id)` | Marks proposal as approved by Core. |
| `executeProposal(id, to, token, amount)` | Executes authorized transfer. |
| `addTokens(token, amount)` | Deposit ERC20 tokens. |
| `withdrawEth(to, amount)` | Owner-only emergency withdrawal. |
| `withdrawTokens(to, token, amount)` | Owner-only token withdrawal. |
| `isProposalApproved / isProposalExecuted` | Status checks. |

---

# 🔗 How the DAO Works (Flow Summary)

1. **User creates proposal** → DaoCore  
2. DAO members **vote** using governance tokens  
3. If **quorum + majority** reached → proposal marked approved  
4. Owner manually calls **DaoTreasury.executeProposal(...)**  
5. Treasury transfers ETH or tokens according to proposal details  
6. State updated: proposal marked executed  

Fully on-chain, transparent, and decentralized.

---

# 🚀 Key features

- Fully modular DAO architecture  
- Real governance logic:  
  - Quorum  
  - Voting periods  
  - Delegation  
  - Execution  
- Treasury with proposal-restricted withdrawals  
- Custom governance token with delegation mechanics  
- Complete proposal lifecycle management  
- On-chain accountability: tracking approvals + executions  
- Lightweight, clean, and production-ready structure  

---

# ✨ Author

Created by **Julio**, demonstrating advanced Solidity development through a complete, multi-contract DAO architecture.

