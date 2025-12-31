# Boss Bridge Audit Report (Only C/H/M)

<p align="center">
<img src="./docs/image/boss-bridge.png" width="400" alt="puppy-raffle">
<br/>

## Project Overview

### Original Project
**Link:** https://github.com/Cyfrin/7-boss-bridge-audit

### About
This project presents a simple bridge mechanism to move our ERC20 token from L1 to an L2 we're building.
The L2 part of the bridge is still under construction, so we don't include it here.

In a nutshell, the bridge allows users to deposit tokens, which are held into a secure vault on L1. Successful deposits trigger an event that our off-chain mechanism picks up, parses it and mints the corresponding tokens on L2.

To ensure user safety, this first version of the bridge has a few security mechanisms in place:

- The owner of the bridge can pause operations in emergency situations.
- Because deposits are permissionless, there's an strict limit of tokens that can be deposited.
- Withdrawals must be approved by a bridge operator.

We plan on launching `L1BossBridge` on both Ethereum Mainnet and ZKSync. 

## Token Compatibility

For the moment, assume *only* the `L1Token.sol` or copies of it will be used as tokens for the bridge. This means all other ERC20s and their [weirdness](https://github.com/d-xo/weird-erc20) is considered out-of-scope. 

## On withdrawals

The bridge operator is in charge of signing withdrawal requests submitted by users. These will be submitted on the L2 component of the bridge, not included here. Our service will validate the payloads submitted by users, checking that the account submitting the withdrawal has first originated a successful deposit in the L1 part of the bridge.

**Preview of Protocol Architecture:**
![Mermaid Diagram of Protocol Architecture](docs/image/token_bridge.svg)

### Roles
- Bridge Owner: A centralized bridge owner who can:
  - pause/unpause the bridge in the event of an emergency
  - set `Signers` (see below)
- Signer: Users who can "send" a token from L2 -> L1. 
- Vault: The contract owned by the bridge that holds the tokens. 
- Users: Users mainly only call `depositTokensToL2`, when they want to send tokens from L1 -> L2. 

### Stats
- **nSLOC:** 391 (Non-comment Source Lines of Code)
- **Key Stats:**
  - Total Issues: 14 (4 High, 4 Medium, 4 Low, 2 Informational)
  - Scope:
 
  ```
  ./src/
  #-- L1BossBridge.sol
  #-- L1Token.sol
  #-- L1Vault.sol
  #-- TokenFactory.sol
  ```
  - Commit Audited: - `07af21653ab3e8a8362bf5f63eb058047f562375`

## Audit Experience
This project represents one of my initial smart contract audits as part of my learning journey in blockchain security through Codehawks. By analyzing the BossBridge protocol, I honed my skills in identifying vulnerabilities, crafting proof-of-concepts (PoCs), and providing actionable remediation recommendations. This audit helped solidify my understanding of critical security concepts such as zero-address checks, deadline enforcement, balanced liquidity ratios, slippage protection, invariant preservation, and proper state management in Solidity smart contracts. It served as a practical bridge between theoretical blockchain security knowledge and real-world auditing skills.

## Repository Contents
- **[Audit Report (Markdown)](docs/Boss-bridge-audit-report.md)** – Comprehensive analysis with detailed findings, code snippets, proof-of-concepts, and remediation recommendations.
- **[Audit Report (PDF)](docs/Boss-bridge-audit-report.pdf)** – Professionally formatted, printable version for easy sharing and review.
- **[Source Code](src)** – The audited contract for reference and testing (included in the report for context).
- **[Test Suite](test)** – Foundry-based tests demonstrating exploits and validations (included in the report for reproducibility).

## 🧠 Learnings

* **Critical & High Issues:**

  * **Arbitrary `from` parameter in deposits (C-01)** shows how **violating the `msg.sender` ownership assumption** can instantly lead to **user fund theft**. Any function pulling tokens must strictly bind the source to the caller — approvals alone are never a sufficient security boundary.

  * **Vault self-transfer mint exploit (C-02)** demonstrates a classic **event-driven bridge failure**, where **off-chain minting logic trusts events instead of economic state changes**. A transfer that results in **zero net balance change** must never be treated as a valid deposit.

  * **Signature replay in withdrawals (C-03)** highlights why **cryptographic authorization without replay protection is fundamentally unsafe**. Every signed action must include **nonces, deadlines, or message-hash tracking** to prevent infinite reuse.

  * **Arbitrary call execution via `sendToL1` (C-04)** proves how dangerous **generic call-forwarding patterns** are in bridge designs. When a bridge owns a vault, **any unrestricted call can become a full vault drain**, even if access control appears correct.

  * These issues reinforce that **bridges fail more often from design and trust assumptions than from classic Solidity bugs** — signatures, events, and ownership relationships must be treated as attack surfaces.

* **High Severity Design Risks:**

  * **Cross-chain signature replay (H-01)** shows why **chain-bound signatures are mandatory** in multi-chain deployments. Without `chainId` binding, a single signature can drain funds across multiple networks.

  * **Missing deposit–withdraw accounting (H-02)** highlights a fatal economic flaw: **off-chain validation is not enforcement**. If withdrawals are not capped on-chain by deposits, the protocol cannot guarantee solvency.

  * **Global deposit limits with no minimums (H-03)** demonstrate how **DoS attacks can be purely economic**. Dust deposits can permanently block legitimate usage without exploiting any reentrancy or logic bug.

  * **Low-level CREATE usage on ZKSync (H-04)** shows that **cross-chain compatibility is a security concern**, not just a deployment detail. Assembly that works on Ethereum can silently break on zk-rollups.

* **Medium Issues & Trust Model Weaknesses:**

  * **Arbitrary external calls via signed messages (M-01)** reinforce that **signer trust must be minimized**, not assumed. Even honest operators can become single points of catastrophic failure.

  * **No expiration in signatures (M-02)** demonstrates how **time-unbounded authorizations increase long-term risk**, especially in bridges expected to run for years.

  * **Public execution of signed payloads (M-03)** highlights how **signature leakage equals execution authority** when no executor binding is enforced.

  * **Gas griefing via unbounded return data (M-04)** shows that **DoS vectors often live in low-level call mechanics**, not just state changes.

* **Bridge-Specific Takeaways:**

  * **Events are not state** — any bridge that mints tokens based solely on emitted events is one invariant away from insolvency.
  * **Signature-based systems must assume compromise**, not trust. Defense-in-depth is mandatory.
  * **Arbitrary call abstractions are incompatible with secure bridges**; withdrawal paths must be explicit and minimal.
  * **Vault ownership relationships magnify blast radius** — one bad call can invalidate all access controls.

* **General Audit Takeaways:**

  * **Economic invariants (locked ≥ minted)** must be enforced on-chain at all times.
  * **Replay protection is not optional** for signed actions.
  * **Multi-chain deployments require chain-aware cryptography**.
  * The most dangerous bugs often arise from **“this is handled off-chain” assumptions**.
  * Strong audits combine **manual reasoning**, **Foundry tests**, **call-trace analysis**, and **threat modeling of trust assumptions** — not just vulnerability scanners.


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
