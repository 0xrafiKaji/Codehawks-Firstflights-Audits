# PasswordStore Audit Report Project 🚀

![Audit Banner](https://res.cloudinary.com/droqoz7lg/image/upload/q_90/dpr_2.0/c_fill,g_auto,h_320,w_320/f_auto/v1/company/oqeneydfjjxss2xqco1h?_a=DATAiZAAZAA0)

## Project Overview

### About
PasswordStore is a smart contract application for storing a password. Users should be able to store a password and then retrieve it later. Others should not be able to access the password.

### Roles
- **Owner:** Only the owner may set and retrieve their password.

### Stats
- **nSLOC:** 20 (Non-comment Source Lines of Code)
- **Complexity Score:** 10 (Simple structure with low cyclomatic complexity)

**Key Stats:**
- Total Issues: 3 (2 High, 1 Info)
- Scope: `src/PasswordStore.sol`
- Commit Audited: `7d55682ddc4301a7b13ae9413095feffd9924566`

## Audit Experience
This project represents my inaugural smart contract audit, drawn from a foundational security course. Through hands-on analysis of the PasswordStore protocol, I delved into the essentials of vulnerability identification, crafting proof-of-concepts, and structuring remediation recommendations. It served as an ideal entry point, solidifying core concepts like storage security, access control patterns, and clear reporting—bridging theoretical learning with practical application in blockchain auditing.

## Repository Contents
- **[Audit Report (Markdown)](docs/PasswordStore-Audit-Report.md)** – Comprehensive analysis with detailed findings, code snippets, proof-of-concepts, and remediation recommendations.
- **[Audit Report (PDF)](docs/PasswordStore-Audit-Report.pdf)** – Professionally formatted, printable version for easy sharing and review.
- **[Source Code](src/PasswordStore.sol)** – The audited contract for reference and testing (included in the report for context).
- **[Test Suite](test/PasswordStore.t.sol)** – Foundry-based tests demonstrating exploits and validations (included in the report for reproducibility).

## Learnings
- **High Issues:** Plaintext on-chain storage exposes secrets; always hash. Missing access controls allow unauthorized changes—use `onlyOwner`.
- **Informational:** Accurate NatSpec prevents confusion.
- **General:** Prioritize storage security and role-based controls in audits. Tools like Foundry and Slither are essential for PoC and detection.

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

*Educational report only. Not financial advice.