# Puppy Raffle Initial Audit Report

![Audit Banner](https://res.cloudinary.com/droqoz7lg/image/upload/q_90/dpr_2.0/c_fill,g_auto,h_320,w_320/f_auto/v1/company/tdkz9rzok2ttktqyhakk?_a=DATAiZAAZAA0)

## Project Overview

### About
Puppy Raffle is a protocol dedicated to raffling off puppy NFTs with varying rarities. The protocol allows users to participate in a raffle to win a unique puppy NFT, with a portion of the entrance fees awarded to the winner and a fee taken by an address designated by the protocol owner. The key functionalities include:

1. Call the `enterRaffle` function with the following parameters:
   - `address[] participants`: A list of addresses that enter. Users can enter themselves multiple times or include a group of friends.
2. Duplicate addresses are not allowed.
3. Users can request a refund of their ticket value by calling the `refund` function.
4. Every X seconds, the raffle can draw a winner and mint a random puppy NFT.
5. The protocol owner sets a `feeAddress` to receive a cut of the entrance fees, with the remaining funds sent to the winner.

### Roles
- **Owner:** The deployer of the protocol, with the ability to change the `feeAddress` using the `changeFeeAddress` function.
- **Fee User:** The address that receives a portion of the raffle entrance fees, as set by the owner.
- **Raffle Entrant:** Any participant who enters the raffle by being included in the `players` array.

### Stats
- **nSLOC:** 143 (Non-comment Source Lines of Code)
- **Key Stats:**
  - Total Issues: 23 (6 High, 6 Medium, 2 Low, 6 Informational, 3 Gas)
  - Scope: `src/PuppyRaffle.sol`
  - Commit Audited: `e30d199697bbc822b646d76533b66b7d529b8ef5`

## Audit Experience
This project represents one of my initial smart contract audits as part of my learning journey in blockchain security through Codehawks. By analyzing the Puppy Raffle protocol, I honed my skills in identifying vulnerabilities, crafting proof-of-concepts (PoCs), and providing actionable remediation recommendations. This audit helped solidify my understanding of critical security concepts such as reentrancy, weak randomness, gas optimization, and proper state management in Solidity smart contracts. It served as a practical bridge between theoretical blockchain security knowledge and real-world auditing skills.

## Repository Contents
- **[Audit Report (Markdown)](docs/PuppyRaffle-Audit-Report.md)** – Comprehensive analysis with detailed findings, code snippets, proof-of-concepts, and remediation recommendations.
- **[Audit Report (PDF)](docs/PuppyRaffle-Audit-Report.pdf)** – Professionally formatted, printable version for easy sharing and review.
- **[Source Code](src/PuppyRaffle.sol)** – The audited contract for reference and testing (included in the report for context).
- **[Test Suite](test/PuppyRaffleTest.t.sol)** – Foundry-based tests demonstrating exploits and validations (included in the report for reproducibility).

## 🧠 Learnings

* **High Issues:**

  * Reentrancy vulnerabilities like in `refundPlayer` (H-1) show why following the **Checks-Effects-Interactions (CEI)** pattern is critical to prevent fund draining.
  * Weak randomness (H-2) in winner selection proves that on-chain entropy sources like `block.timestamp` or `msg.sender` are predictable — use **Chainlink VRF** or commit-reveal schemes instead.
  * Arithmetic overflows (H-3) in older Solidity versions emphasize the importance of **upgrading to Solidity ≥0.8.0** or using **SafeMath**.
  * Type truncation bugs (H-4) show that unsafe casts (e.g., `uint256 → uint64`) can silently corrupt accounting logic.
  * Improper refund handling (H-5) that inserts `address(0)` instead of removing entries can **halt protocol flow** — state consistency is crucial.
  * Front-running risk (H-6) highlights that **transaction ordering dependence (TOD)** can be exploited — avoid user-controlled timing or combine with **off-chain automation/oracles**.

* **Medium Issues:**

  * Inefficient nested loops (M-1) cause **gas-based Denial-of-Service (DoS)**; mappings or sets offer O(1) checks instead of O(n²).
  * Missing input validation (M-2) shows how simple checks (zero address, duplicates, etc.) prevent logic abuse and improve UX.
  * Ambiguous return values (M-3) stress the importance of **explicit result signaling** (return tuple or revert).
  * `block.timestamp` reliance (M-4) demonstrates miner influence; prefer **block.number** or oracle-based timing.
  * Balance mismatch (M-5) reveals that comparing `address(this).balance` directly to tracked fees can **lock funds**; always separate accounting logic.
  * Handling of smart contract winners (M-6) without fallback functions underlines the need for **pull-payment** patterns.

* **Low / Informational:**

  * Using outdated compiler versions (L/I-01) shows the necessity of staying updated for **built-in safety checks and bug fixes**.
  * Rarity miscalculation (L/I-2) teaches that **probability math must match user expectations** to ensure fairness and transparency.
  * Floating compiler pragmas (I-1) risk inconsistent builds — always lock to a specific compiler version.
  * Zero-address validation (I-2) and CEI adherence (I-3) improve basic contract hygiene.
  * Removing magic numbers (I-4) and unused code (I-5) boosts maintainability.
  * Adequate test coverage (I-6) validates all invariants before deployment.

* **Gas / Code Quality:**

  * Constant/immutable variables (G-1) and loop caching (G-2) significantly cut gas costs.
  * Consistent naming (CI-1) enhances readability, easing both audits and upgrades.

* **General Takeaways:**

  * Always **test reentrancy, randomness, and payment logic** thoroughly.
  * Prioritize **secure randomness, explicit state handling, and clear accounting**.
  * Tools like **Foundry**, **Slither**, and **Echidna** are invaluable for detecting vulnerabilities and generating reproducible PoCs.
  * A strong audit process combines **manual reasoning + automated analysis** + **comprehensive unit testing** for maximum reliability.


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