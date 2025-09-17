;; Title: BitTrust Protocol
;;
;; Summary: 
;; Revolutionary Bitcoin-native lending ecosystem that transforms borrowing 
;; through reputation-based collateral optimization and trustless credit scoring.
;;
;; Description:
;; BitTrust Protocol pioneers the future of decentralized finance on Bitcoin's 
;; Layer 2 by introducing an intelligent lending marketplace where borrowers 
;; earn trust through consistent repayment behavior. The protocol reduces 
;; capital inefficiency in DeFi by rewarding reliable borrowers with lower 
;; collateral requirements and preferential interest rates.
;;
;; Key Innovations:
;; - Dynamic Trust Scoring: On-chain reputation system that evolves with user behavior
;; - Adaptive Collateral Engine: Smart collateral requirements that decrease with proven reliability
;; - Risk-Calibrated Pricing: Interest rates automatically adjust based on borrower trust levels
;; - Bitcoin-Secured Infrastructure: Built on Stacks for maximum security and decentralization
;; - Capital Efficiency Focus: Unlock more capital for productive use across the ecosystem
;;
;; The protocol creates a virtuous cycle where responsible financial behavior 
;; is rewarded with better borrowing terms, fostering a sustainable and 
;; self-improving lending ecosystem on Bitcoin.

;; CONTRACT CONSTANTS

(define-constant CONTRACT-OWNER tx-sender)

;; ERROR CONSTANTS

(define-constant ERR-UNAUTHORIZED (err u1))
(define-constant ERR-INSUFFICIENT-BALANCE (err u2))
(define-constant ERR-INVALID-AMOUNT (err u3))
(define-constant ERR-LOAN-NOT-FOUND (err u4))
(define-constant ERR-LOAN-DEFAULTED (err u5))
(define-constant ERR-INSUFFICIENT-SCORE (err u6))
(define-constant ERR-ACTIVE-LOAN (err u7))
(define-constant ERR-NOT-DUE (err u8))
(define-constant ERR-INVALID-DURATION (err u9))
(define-constant ERR-INVALID-LOAN-ID (err u10))

;; TRUST SCORE PARAMETERS

(define-constant MIN-SCORE u50)
(define-constant MAX-SCORE u100)
(define-constant MIN-LOAN-SCORE u70)

;; DATA STRUCTURES

(define-map UserScores
  { user: principal }
  {
    score: uint,
    total-borrowed: uint,
    total-repaid: uint,
    loans-taken: uint,
    loans-repaid: uint,
    last-update: uint,
  }
)

(define-map Loans
  { loan-id: uint }
  {
    borrower: principal,
    amount: uint,
    collateral: uint,
    due-height: uint,
    interest-rate: uint,
    is-active: bool,
    is-defaulted: bool,
    repaid-amount: uint,
  }
)

(define-map UserLoans
  { user: principal }
  { active-loans: (list 20 uint) }
)

;; STATE VARIABLES

(define-data-var next-loan-id uint u0)
(define-data-var total-stx-locked uint u0)

;; USER TRUST MANAGEMENT

;; Initialize Trust Profile
;; Creates a new trust profile for first-time users entering the BitTrust ecosystem
(define-public (initialize-score)
  (let ((sender tx-sender))
    (asserts! (is-none (map-get? UserScores { user: sender })) ERR-UNAUTHORIZED)
    (ok (map-set UserScores { user: sender } {
      score: MIN-SCORE,
      total-borrowed: u0,
      total-repaid: u0,
      loans-taken: u0,
      loans-repaid: u0,
      last-update: stacks-block-height,
    }))
  )
)

;; CORE LENDING OPERATIONS

;; Request Loan with Dynamic Collateral
;; Enables borrowers to request loans with collateral requirements based on their trust score
(define-public (request-loan
    (amount uint)
    (collateral uint)
    (duration uint)
  )
  (let (
      (sender tx-sender)
      (loan-id (+ (var-get next-loan-id) u1))
      (user-score (unwrap! (map-get? UserScores { user: sender }) ERR-UNAUTHORIZED))
      (active-loans (default-to { active-loans: (list) } (map-get? UserLoans { user: sender })))
    )
    ;; Validate borrower eligibility and loan parameters
    (asserts! (>= (get score user-score) MIN-LOAN-SCORE) ERR-INSUFFICIENT-SCORE)
    (asserts! (<= (len (get active-loans active-loans)) u5) ERR-ACTIVE-LOAN)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (and (> duration u0) (<= duration u52560)) ERR-INVALID-DURATION)
    ;; Maximum ~1 year assuming 10-minute blocks
    
    ;; Calculate trust-based collateral requirement
    (let ((required-collateral (calculate-required-collateral amount (get score user-score))))
      (asserts! (>= collateral required-collateral) ERR-INSUFFICIENT-BALANCE)
      
      ;; Secure collateral in protocol
      (try! (stx-transfer? collateral sender (as-contract tx-sender)))
      
      ;; Create loan record
      (map-set Loans { loan-id: loan-id } {
        borrower: sender,
        amount: amount,
        collateral: collateral,
        due-height: (+ stacks-block-height duration),
        interest-rate: (calculate-interest-rate (get score user-score)),
        is-active: true,
        is-defaulted: false,
        repaid-amount: u0,
      })
      
      ;; Update borrower's active loans
      (try! (update-user-loans sender loan-id))
      
      ;; Disburse loan amount to borrower
      (as-contract (try! (stx-transfer? amount tx-sender sender)))
      
      ;; Update protocol state
      (var-set next-loan-id loan-id)
      (var-set total-stx-locked (+ (var-get total-stx-locked) collateral))
      (ok loan-id)
    )
  )
)

;; Execute Loan Repayment
;; Processes loan repayments and updates borrower trust scores accordingly
(define-public (repay-loan
    (loan-id uint)
    (amount uint)
  )
  (let (
      (sender tx-sender)
      (loan (unwrap! (map-get? Loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
    )
    ;; Validate repayment authorization and loan status
    (asserts! (is-eq sender (get borrower loan)) ERR-UNAUTHORIZED)
    (asserts! (get is-active loan) ERR-LOAN-NOT-FOUND)
    (asserts! (not (get is-defaulted loan)) ERR-LOAN-DEFAULTED)
    (asserts! (<= loan-id (var-get next-loan-id)) ERR-INVALID-LOAN-ID)
    
    ;; Process repayment
    (let ((total-due (calculate-total-due loan)))
      (asserts! (>= amount u0) ERR-INVALID-AMOUNT)
      
      ;; Accept repayment into protocol
      (try! (stx-transfer? amount sender (as-contract tx-sender)))
      
      ;; Update loan repayment status
      (let ((new-repaid-amount (+ (get repaid-amount loan) amount)))
        (map-set Loans { loan-id: loan-id }
          (merge loan {
            repaid-amount: new-repaid-amount,
            is-active: (< new-repaid-amount total-due),
          })
        )
        
        ;; Process full loan closure
        (if (>= new-repaid-amount total-due)
          (begin
            ;; Reward borrower with improved trust score
            (try! (update-credit-score sender true loan))
            ;; Return collateral to borrower
            (as-contract (try! (stx-transfer? (get collateral loan) tx-sender sender)))
            ;; Update protocol collateral tracking
            (var-set total-stx-locked
              (- (var-get total-stx-locked) (get collateral loan))
            )
          )
          true
        )
        (ok true)
      )
    )
  )
)