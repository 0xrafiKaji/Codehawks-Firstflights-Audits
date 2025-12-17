# ThunderLoan Audit Report

<br/>
<p align="center">
<img src="./docs/image/thunder-loan.svg" width="700" alt="thunder-loans">
</p>
<br/>

## Project Overview

### Original Project
**Link:** https://github.com/Cyfrin/6-thunder-loan-audit/tree/main

### About
The ⚡️ThunderLoan⚡️ protocol is meant to do the following:

1. Give users a way to create flash loans
2. Give liquidity providers a way to earn money off their capital

Liquidity providers can `deposit` assets into `ThunderLoan` and be given `AssetTokens` in return. These `AssetTokens` gain interest over time depending on how often people take out flash loans!

What is a flash loan? 

A flash loan is a loan that exists for exactly 1 transaction. A user can borrow any amount of assets from the protocol as long as they pay it back in the same transaction. If they don't pay it back, the transaction reverts and the loan is cancelled.

Users additionally have to pay a small fee to the protocol depending on how much money they borrow. To calculate the fee, we're using the famous on-chain TSwap price oracle.

We are planning to upgrade from the current `ThunderLoan` contract to the `ThunderLoanUpgraded` contract. Please include this upgrade in scope of a security review.

**Preview of Protocol Architecture:**
![Mermaid Diagram of Protocol Architecture](docs/image/protocol-architecture.png)

### Roles
- Owner: The owner of the protocol who has the power to upgrade the implementation. 
- Liquidity Provider: A user who deposits assets into the protocol to earn interest. 
- User: A user who takes out flash loans from the protocol.

### Stats
- **nSLOC:** 391 (Non-comment Source Lines of Code)
- **Key Stats:**
  - Total Issues: 14 (4 High, 4 Medium, 4 Low, 2 Informational)
  - Scope: `8803f851f6b37e99eab2e94b4690c8b70e26b3f6`
  ```
  #-- interfaces
  |   #-- IFlashLoanReceiver.sol
  |   #-- IPoolFactory.sol
  |   #-- ITSwapPool.sol
  |   #-- IThunderLoan.sol
  #-- protocol
  |   #-- AssetToken.sol
  |   #-- OracleUpgradeable.sol
  |   #-- ThunderLoan.sol
  #-- upgradedProtocol
      #-- ThunderLoanUpgraded.sol
  ```
  - Commit Audited: - `8803f851f6b37e99eab2e94b4690c8b70e26b3f6`

## Audit Experience
This project represents one of my initial smart contract audits as part of my learning journey in blockchain security through Codehawks. By analyzing the T-Swap protocol, I honed my skills in identifying vulnerabilities, crafting proof-of-concepts (PoCs), and providing actionable remediation recommendations. This audit helped solidify my understanding of critical security concepts such as zero-address checks, deadline enforcement, balanced liquidity ratios, slippage protection, invariant preservation, and proper state management in Solidity smart contracts. It served as a practical bridge between theoretical blockchain security knowledge and real-world auditing skills.

## Repository Contents
- **[Audit Report (Markdown)](docs/ThunderLoan_audit_report.md)** – Comprehensive analysis with detailed findings, code snippets, proof-of-concepts, and remediation recommendations.
- **[Audit Report (PDF)](docs/ThunderLoan_audit_report.pdf)** – Professionally formatted, printable version for easy sharing and review.
- **[Source Code](src)** – The audited contract for reference and testing (included in the report for context).
- **[Test Suite](test)** – Foundry-based tests demonstrating exploits and validations (included in the report for reproducibility).

## 🧠 Learnings

* **Critical & High Issues:**

  * **Broken exchange-rate accounting (H-01)** demonstrates how **mixing units (asset tokens vs underlying tokens)** can silently destroy a protocol’s revenue model. Interest and fee accrual must always be derived from **total underlying value**, not token supply.
  * **Flash loan repayment via `deposit()` (H-02)** shows how **double-counting fees and updating state in the wrong order** can enable **single-transaction pool drainage**. Repayment paths must be strictly isolated from liquidity provisioning logic.
  * **Updating exchange rates on normal deposits (H-03)** highlights a severe design flaw where **LPs are charged flash-loan fees without any loan occurring**, completely inverting protocol incentives and making sustainable liquidity impossible.
  * **Upgradeable storage collisions (H-04)** prove that **incorrect storage layout changes** can catastrophically break core protocol economics. Every upgrade must include explicit **storage migration and validation**, not just logic changes.
  * These issues emphasize that **economic correctness is as critical as access control** — no reentrancy or permission bug is needed if the math itself is wrong.

* **Medium Issues:**

  * **Spot-price oracle reliance (M-01)** shows why **manipulation-resistant pricing** (TWAP or Chainlink-style feeds) is mandatory when prices directly influence fees. Spot prices enable near-free capital extraction.
  * **Token removal without exit paths (M-02)** demonstrates how **administrative actions can permanently lock user funds** if redemption invariants are not preserved. Governance actions must never strand user capital.
  * **Fee-on-transfer token incompatibility (M-03)** reinforces the importance of **measuring actual received balances**, not trusting user-supplied amounts — a classic over-minting vector.
  * **Centralized owner privileges (M-04)** underline the systemic risk of **single-key upgrades**. Even correct code becomes unsafe without multisigs, timelocks, or governance constraints.

* **Low / Informational:**

  * **Missing oracle validation (L-01)** and **lack of defensive checks** reduce robustness and can cause unexpected downstream reverts.
  * **Missing events for critical state changes (L-02)** harm transparency and off-chain observability, making monitoring and incident response harder.
  * **Initializer front-running risks (L-03)** highlight common pitfalls in upgradeable deployments where improper initialization can compromise ownership or configuration.
  * **Empty upgrade hooks and unused code (L-04, I-01, I-02)** increase cognitive load during reviews and raise the risk of future mistakes — clean code is a security feature.

* **Gas Optimization & Code Quality:**

  * Avoid updating state (exchange rates, fees) unless **economically justified** — unnecessary writes increase gas costs and expand attack surface.
  * Emit events for all governance-controlled parameters to improve traceability.
  * Remove unused interfaces and imports to reduce bytecode size and reviewer ambiguity.
  * Clear separation of concerns (deposit, redeem, flashloan, repay) improves auditability and prevents cross-function exploits.

* **General Takeaways:**

  * **Economic invariants must be explicitly defined and tested**, not assumed. Exchange rates, fee flows, and LP value must always reconcile with underlying balances.
  * **Flash loan logic must be self-contained** — allowing repayments through user-facing liquidity functions is extremely dangerous.
  * **Upgradeable protocols require upgrade-specific audits**, including storage layout analysis and migration testing.
  * **Oracle trust assumptions must be documented and enforced**; otherwise, fee logic becomes attacker-controlled.
  * Comprehensive testing should include **unit tests, economic simulations, invariant tests, and upgrade tests**.
  * The strongest audits combine **manual reasoning** with **tooling (Foundry, Slither, fuzzing, storage diffing)** to catch both logic flaws and systemic design errors.

## Contact
[![Auditor](https://img.shields.io/badge/-Auditor-0A66C2?style=flat&logo=shield&logoColor=white
)](https://github.com/0xrafiKaji) 
[![X](https://img.shields.io/badge/-X-000000?style=flat&logo=x&logoColor=white
)](https://x.com/0xrafiKaji) 
[![Discord](https://img.shields.io/badge/-Discord-5865F2?style=flat&logo=discord&logoColor=white
)](discordapp.com/users/906905224365625355) 
[![Email](https://img.shields.io/badge/-Gmail-EA4335?style=flat&logo=gmail&logoColor=white)](rafiwork2023@gmail.com)
[![Telegram](https://img.shields.io/badge/-Telegram-0088CC?style=flat&logo=telegram&logoColor=white)](https://t.me/OxrafiKaji)

> For private audits: DM me!

*Educational report only. Not financial advice.*
