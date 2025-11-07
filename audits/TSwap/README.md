# T-Swap Initial Audit Report

![Audit Banner](https://res.cloudinary.com/droqoz7lg/image/upload/q_90/dpr_2.0/c_fill,g_auto,h_320,w_320/f_auto/v1/company/yy5s3jzxfd9zula8go0q?_a=DATAiZAAZAA0)

## Project Overview

### About
This project is meant to be a permissionless way for users to swap assets between each other at a fair price. You can think of T-Swap as a decentralized asset/token exchange (DEX).
T-Swap is known as an [Automated Market Maker (AMM)](https://chain.link/education-hub/what-is-an-automated-market-maker-amm) because it doesn't use a normal "order book" style exchange, instead it uses "Pools" of an asset.
It is similar to Uniswap. To understand Uniswap, please watch this video: [Uniswap Explained](https://www.youtube.com/watch?v=DLu35sIqVTM)

### Roles
- **Liquidity Providers:** Users who have liquidity deposited into the pools. Their shares are represented by the LP ERC20 tokens. They gain a 0.3% fee every time a swap is made.
- **Users:** Users who want to swap tokens.

### Stats
- **nSLOC:** 276 (Non-comment Source Lines of Code)
- **Key Stats:**
  - Total Issues: 32 (1 Critical, 7 High, 6 Medium, 13 Low, 2 Informational, 3 Gas)
  - Scope: `src/PoolFactory.sol` & `src/TSwapPool.sol`
  - Commit Audited: -

## Audit Experience
This project represents one of my initial smart contract audits as part of my learning journey in blockchain security through Codehawks. By analyzing the T-Swap protocol, I honed my skills in identifying vulnerabilities, crafting proof-of-concepts (PoCs), and providing actionable remediation recommendations. This audit helped solidify my understanding of critical security concepts such as zero-address checks, deadline enforcement, balanced liquidity ratios, slippage protection, invariant preservation, and proper state management in Solidity smart contracts. It served as a practical bridge between theoretical blockchain security knowledge and real-world auditing skills.

## Repository Contents
- **[Audit Report (Markdown)](docs/TSwap-Audit-Report.md)** – Comprehensive analysis with detailed findings, code snippets, proof-of-concepts, and remediation recommendations.
- **[Audit Report (PDF)](docs/TSwap-Audit-Report.pdf)** – Professionally formatted, printable version for easy sharing and review.
- **[Source Code](src/TSwapPool.sol)** – The audited contract for reference and testing (included in the report for context).
- **[Source Code](src/PoolFactory.sol)** – The audited contract for reference and testing (included in the report for context).
- **[Test Suite](test/unit)** – Foundry-based tests demonstrating exploits and validations (included in the report for reproducibility).

## 🧠 Learnings

* **Critical & High Issues:**

  * Logic flaws like the **unbounded giveaway in `_swap` (C-01)** demonstrate how **violating the `x*y=k` invariant** can completely drain liquidity pools. Every AMM must enforce invariant safety before and after swaps.
  * **Missing validation (H-01, M-01, L-02)** in constructors and pool creation functions shows why **zero address checks** are critical for deployment safety — one bad config can permanently brick the protocol.
  * **Unused or missing deadline checks (H-02)** highlight the importance of enforcing transaction timing to prevent stale or front-run transactions.
  * **Incorrect math constants (H-03)** in swap functions prove that even a small error in fee multipliers (e.g., using `10000` instead of `1000`) can overcharge users by 10×. Always verify AMM formulas precisely.
  * **Lack of slippage protection (H-04)** exposes users to **MEV and front-running**, underlining the need for `maxInputAmount` or `minOutputAmount` parameters in all swap functions.
  * **Logic reversal bugs (H-05)** like using `swapExactOutput` instead of `swapExactInput` in wrappers cause major user-facing errors — naming and parameter consistency are vital in DeFi APIs.
  * **Incentive systems (H-06)** must never alter pool reserves directly. Reward logic should be isolated from liquidity math to maintain constant product invariants.
  * **Imbalanced initial deposits (H-07)** show why **ratio enforcement** during first liquidity seeding is essential; otherwise, attackers can create skewed pools and exploit price manipulation.

* **Medium Issues:**

  * **Missing validations (M-02–M-06)** — such as preventing self-paired pools or zero reserve inputs — can break pricing logic and allow invalid pool creation.
  * **API completeness issues (M-03)** emphasize including both input and output caps for safe swaps.
  * **Zero-value deposits (M-04)** and unchecked inputs cause misleading user experiences and can affect fee distribution accuracy.

* **Low / Informational:**

  * **Dead custom errors (L-01)** and **redundant code paths** bloat bytecode and increase deployment gas costs.
  * **Event parameter mistakes (L-06, L-08)** and **misleading revert messages (L-07, L-09, L-12)** highlight the importance of developer ergonomics — clear revert strings and indexed events simplify debugging and off-chain analysis.
  * **Magic numbers (L-13)** and missing NatSpec (L-10) reduce readability; use constants and proper documentation.
  * **Interface checks (L-04, L-05)** ensure only valid ERC-20 tokens are accepted, preventing misbehaving token contracts from bricking pool logic.
  * **Minor CEI pattern lapses (I-01)** still matter — they preserve predictable state flow and safe fund movement.

* **Gas Optimization & Code Quality:**

  * Avoid unnecessary local variables (G-02) and redundant constant inclusions (G-01).
  * Use `external` visibility where possible (G-03) to cut call overhead.
  * Custom errors and immutables save significant gas and improve revert clarity.
  * Consistent code patterns make automated analysis tools like **Slither** and **Foundry fuzzers** more effective.

* **General Takeaways:**

  * **Invariant testing** (`x * y = k`) should be part of every AMM’s Foundry test suite — even small logic incentives or wrong math constants can break it.
  * **Front-running and slippage protection** must always be enforced at both protocol and UI level.
  * **Constructor and deployment validations** are the first line of defense against protocol-wide failure.
  * **Mathematical correctness** in fee and price functions is non-negotiable — even a single misplaced zero can completely distort economics.
  * Comprehensive test coverage (unit + fuzz + invariant) is mandatory before mainnet release.
  * Combining **manual reasoning** with **tooling (Slither, Foundry, Echidna)** gives the best coverage and helps uncover subtle invariants, logic, and math bugs early.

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