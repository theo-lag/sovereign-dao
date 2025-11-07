# **SovereignDAO: Decentralized Governance for Bitcoin Layer 2**

### Empowering Bitcoin holders with transparent, trustless governance built on Stacks

---

## 🧭 System Overview

**SovereignDAO** is a decentralized governance protocol enabling Bitcoin communities to coordinate, vote, and manage shared treasuries on the **Stacks blockchain** — a Layer 2 network that anchors security to Bitcoin.

The protocol introduces **democratic decision-making**, **adaptive parameters**, and **on-chain transparency**, ensuring that all governance operations — from proposal submission to fund allocation — remain verifiable, censorship-resistant, and fair.

SovereignDAO bridges Bitcoin’s immutability with scalable governance primitives, establishing a foundation for **sovereign communities**, **collective asset management**, and **decentralized funding ecosystems**.

---

## ⚙️ Key Features

* **On-chain governance:** Fully transparent voting and proposal lifecycle.
* **Delegated participation:** Members can delegate voting power to trusted participants.
* **Adaptive governance:** Configurable parameters for evolving community needs.
* **Treasury management:** Secure, rule-based allocation of pooled STX assets.
* **Proportional rewards:** Members earn returns based on voting power and participation.
* **Multi-sig emergency controls:** Safeguards during critical protocol states.
* **Anti-plutocracy mechanisms:** Ensures fair representation and mitigates whale dominance.
* **Immutable audit trails:** Every operation recorded on-chain for verifiability.

---

## 🏗️ Contract Architecture

The SovereignDAO protocol is implemented as a **single Clarity smart contract** structured around modular registries and maps to maintain extensibility and on-chain traceability.

### **Core Modules**

| Module               | Purpose                                                                        |
| :------------------- | :----------------------------------------------------------------------------- |
| **Members Registry** | Tracks DAO participants, their voting power, and contribution history.         |
| **Proposals**        | Stores metadata and state for governance proposals, including voting outcomes. |
| **Votes**            | Records per-member voting decisions per proposal.                              |
| **Delegations**      | Enables flexible vote delegation with expiry mechanisms.                       |
| **Emergency Admins** | Defines multi-sig control for emergency state activation.                      |
| **Return Pools**     | Manages reward distribution after successful treasury operations.              |
| **Claims**           | Tracks member claim status for distributed returns.                            |

---

## 🧩 System Components

### **1. Governance Layer**

Manages proposals, voting, delegation, and quorum validation.

* **Proposal Creation:** Requires a submission fee and ensures valid parameters.
* **Voting:** Weighted by STX-backed voting power.
* **Execution:** Proposals are executed only after a timelock delay for transparency.

### **2. Treasury Layer**

Handles protocol-owned assets and distributes returns to members.

* **Return Pools:** Reward distributions tied to executed proposals.
* **Claims:** Members claim proportional rewards post distribution period.

### **3. Control Layer**

Provides safety and configurability through admin and emergency functions.

* **Emergency Controls:** Can pause or restrict operations during network anomalies.
* **Parameter Management:** DAO-admin adjustable parameters such as quorum, fees, and thresholds.

---

## 🔄 Data Flow

```text
 ┌──────────────────────────────────────────────────────────────┐
 │                      MEMBER ACTION FLOW                      │
 └──────────────────────────────────────────────────────────────┘

 [Join DAO / Stake STX]
          │
          ▼
 [Create Proposal] ────────► Validated & Stored in `proposals`
          │
          ▼
 [Voting Period] ──────────► Votes recorded in `votes`
          │
          ▼
 [Proposal Ends] ──────────► Quorum & Majority Check
          │
          ▼
 [Execution Timelock] ─────► Proposal status = executed
          │
          ▼
 [Return Pool Created] ────► Members claim rewards via `claim-returns`
          │
          ▼
 [Audit Trail] ────────────► All actions immutably recorded on-chain
```

---

## 🧱 Contract Data Structures

### **Maps & Variables**

| Name               | Type                            | Purpose                                        |
| :----------------- | :------------------------------ | :--------------------------------------------- |
| `members`          | `principal → struct`            | DAO member state (voting power, contributions) |
| `proposals`        | `uint → struct`                 | Governance proposals and their metadata        |
| `votes`            | `{proposal-id, voter} → struct` | Tracks individual voting records               |
| `delegations`      | `principal → struct`            | Active delegations with expiry blocks          |
| `return-pools`     | `uint → struct`                 | Pool of distributed returns from treasury      |
| `member-claims`    | `{member, pool-id} → struct`    | Individual claim status per pool               |
| `emergency-admins` | `principal → bool`              | Registered multi-sig emergency controllers     |
| `dao-parameters`   | `var`                           | Global configurable governance parameters      |
| `treasury-balance` | `var`                           | Tracks current treasury balance in STX         |

---

## 🔐 Security & Safeguards

* **Emergency State:** Can halt proposal creation or execution during anomalies.
* **Timelock Execution:** Prevents instant proposal execution — ensuring community oversight.
* **Validation Checks:** Prevents unauthorized or invalid operations via strong assertions.
* **Delegation Limits:** Prevents infinite delegation loops or expired delegations.
* **Immutable Logging:** All state changes are auditable on-chain.

---

## 🧮 Governance Parameters

| Parameter             | Description                              | Default        |
| :-------------------- | :--------------------------------------- | :------------- |
| `proposal-fee`        | STX fee required to submit proposals     | `0.1 STX`      |
| `min-proposal-amount` | Minimum treasury allocation per proposal | `1 STX`        |
| `max-proposal-amount` | Maximum allocation per proposal          | `1000 STX`     |
| `voting-delay`        | Delay before voting starts (in blocks)   | `100`          |
| `voting-period`       | Duration of voting (in blocks)           | `144 (~1 day)` |
| `timelock-period`     | Delay before execution post-approval     | `72 (~12h)`    |
| `quorum-threshold`    | % of members required for validity       | `50%`          |
| `super-majority`      | % approval needed to pass proposals      | `66.7%`        |

---

## 🧠 Extensibility

SovereignDAO is designed for **future composability** within the Stacks ecosystem.
Planned extensions include:

* **Cross-DAO collaborations**
* **BTC-yield treasury management**
* **Automated reward streaming**
* **Off-chain governance data indexing (via Hiro API)**

---

## 🚀 Deployment

**Prerequisites:**

* Stacks CLI or Clarinet development environment
* Testnet STX for deployment

**Deployment Steps:**

```bash
clarinet test
clarinet deploy --network=testnet
```

**Contract Entry Point:**

```
contracts/sovereigndao.clar
```

---

## 📜 License

**MIT License**
Copyright © 2025
Developed for the Stacks and Bitcoin open governance community.

---

## 🧑‍💻 Maintainers

**Lead Developer:** Theophilus
**Language:** [Clarity](https://docs.stacks.co/write-smart-contracts/clarity-language)
**Network:** Stacks (Bitcoin Layer 2)
