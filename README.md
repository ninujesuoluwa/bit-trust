# BitTrust Protocol

## Overview

**BitTrust Protocol** is a **Bitcoin-native decentralized lending system** built on **Stacks smart contracts**.
It introduces a **trust-based credit model** that rewards responsible borrowing with **reduced collateral requirements** and **preferential interest rates**, unlocking new levels of **capital efficiency in DeFi**.

The system creates a **self-reinforcing lending ecosystem** where trust, transparency, and security converge — powered by **Bitcoin finality**.

---

## Key Features

* **Dynamic Trust Scoring** – borrowers build reputation through on-chain repayment history.
* **Adaptive Collateral Engine** – collateral requirements decrease as borrowers demonstrate reliability.
* **Risk-Calibrated Pricing** – interest rates auto-adjust according to borrower trust scores.
* **Bitcoin-Secured Infrastructure** – deployed on **Stacks L2**, inheriting Bitcoin’s immutability and security.
* **Capital Efficiency** – liquidity providers and borrowers benefit from optimized capital flows.

---

## System Overview

The protocol is structured around **three core modules**:

1. **User Trust Management**

   * Initializes and maintains borrower trust scores.
   * Trust score dynamically evolves with repayment success or defaults.

2. **Core Lending Operations**

   * Loan requests with collateral requirements based on trust.
   * Loan repayments that update credit scores and return collateral.
   * Loan default processing by protocol administrators.

3. **Risk & Credit Engine**

   * Trust-based collateral ratio calculation.
   * Risk-adjusted interest rate modeling.
   * Penalties and rewards tied to repayment behavior.

---

## Contract Architecture

### Data Structures

* **UserScores**
  Tracks borrower reputation:

  ```clarity
  { score, total-borrowed, total-repaid, loans-taken, loans-repaid, last-update }
  ```

* **Loans**
  Records individual loan state:

  ```clarity
  { borrower, amount, collateral, due-height, interest-rate, is-active, is-defaulted, repaid-amount }
  ```

* **UserLoans**
  Tracks borrower’s active loan IDs.

---

### State Variables

* **next-loan-id** – incremental counter for unique loan identifiers.
* **total-stx-locked** – total collateral locked in protocol.

---

### Key Functions

**Public Functions**

* `initialize-score` → Sets up trust profile for first-time users.
* `request-loan` → Opens a loan with dynamic collateral based on trust score.
* `repay-loan` → Handles partial/full loan repayments, updates trust score, and unlocks collateral.
* `mark-loan-defaulted` → Allows administrator to flag overdue loans as defaulted.

**Private Functions**

* `calculate-required-collateral` → Adjusts collateral ratio by trust score.
* `calculate-interest-rate` → Computes borrower-specific interest rate.
* `calculate-total-due` → Determines principal + interest obligation.
* `update-credit-score` → Evolves borrower reputation after repayment or default.
* `update-user-loans` → Manages borrower’s active loan list.

**Read-Only Functions**

* `get-user-score` → Returns user trust profile.
* `get-loan` → Fetches complete loan details.
* `get-user-active-loans` → Lists borrower’s active loans.

---

## Data Flow

1. **User Onboarding**

   * A new borrower calls `initialize-score`.
   * Trust profile created with **baseline score (50)**.

2. **Loan Request**

   * Borrower requests loan with `request-loan`.
   * Collateral calculated via `calculate-required-collateral`.
   * Loan record created and collateral locked in protocol.
   * STX amount disbursed to borrower.

3. **Repayment**

   * Borrower repays loan with `repay-loan`.
   * On full repayment: trust score increases, collateral returned.
   * On partial repayment: loan remains active until due.

4. **Default Handling**

   * If loan expires without repayment, admin executes `mark-loan-defaulted`.
   * Trust score penalized, collateral seized by protocol.

---

## Security & Trust Assumptions

* **Collateral Escrowed** – Collateral is always secured by protocol contracts.
* **Credit Risk Bounded** – Defaults penalize trust score, limiting future borrowing capacity.
* **Admin Controls** – Loan default marking restricted to protocol owner (can be extended to DAO governance).

---

## Future Extensions

* DAO-based governance for loan default handling.
* Tokenized credit reputation as composable DeFi primitive.
* Integration with liquidity pools and lending markets.
* Cross-protocol credit interoperability on Bitcoin L2.

---

## License

MIT License.
