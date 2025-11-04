;; Excess Heat Payouts Contract
;; Determines and executes insurance payouts based on heat event severity and duration
;; Integrates data from temperature oracle, duration tracking, and vulnerability scaling

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u400))
(define-constant err-unauthorized (err u401))
(define-constant err-policy-exists (err u402))
(define-constant err-policy-not-found (err u403))
(define-constant err-policy-inactive (err u404))
(define-constant err-insufficient-funds (err u405))
(define-constant err-invalid-amount (err u406))
(define-constant err-payout-exists (err u407))
(define-constant err-threshold-not-met (err u408))
(define-constant err-invalid-dates (err u409))

;; Payout tier thresholds (severity scores)
(define-constant tier1-threshold u300)   ;; Minor heat event
(define-constant tier2-threshold u500)   ;; Moderate heat event  
(define-constant tier3-threshold u800)   ;; Severe heat event
(define-constant tier4-threshold u1200)  ;; Critical heat event

;; Base payout amounts (in micro-STX: 1 STX = 1,000,000 micro-STX)
(define-constant tier1-payout u10000000)    ;; 10 STX
(define-constant tier2-payout u25000000)    ;; 25 STX
(define-constant tier3-payout u50000000)    ;; 50 STX
(define-constant tier4-payout u100000000)   ;; 100 STX

;; Policy parameters
(define-constant min-coverage-amount u5000000)   ;; 5 STX minimum
(define-constant max-coverage-amount u500000000) ;; 500 STX maximum
(define-constant min-premium u100000)            ;; 0.1 STX minimum premium

;; Data Variables
(define-data-var admin principal contract-owner)
(define-data-var total-policies uint u0)
(define-data-var active-policies uint u0)
(define-data-var total-payouts uint u0)
(define-data-var total-payout-amount uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps
;; Insurance policies
(define-map policies
  { policy-id: uint }
  {
    holder: principal,
    location: (string-ascii 50),
    coverage-amount: uint,
    premium-paid: uint,
    start-date: uint,
    end-date: uint,
    active: bool,
    claims-count: uint,
    total-claimed: uint,
    created-at: uint
  }
)

;; Policy lookup by holder
(define-map holder-policies
  principal
  (list 20 uint)  ;; List of policy IDs
)

;; Payout records
(define-map payouts
  { policy-id: uint, payout-id: uint }
  {
    event-date: uint,
    severity-score: uint,
    base-payout: uint,
    vulnerability-multiplier: uint,
    final-payout: uint,
    tier: (string-ascii 20),
    paid: bool,
    paid-at: uint
  }
)

;; Payout counters per policy
(define-map policy-payout-count
  uint
  uint
)

;; Claim triggers - record when conditions are met
(define-map claim-triggers
  { location: (string-ascii 50), date: uint }
  {
    severity-score: uint,
    triggered: bool,
    triggered-at: uint,
    policies-eligible: uint
  }
)

;; Read-only functions

(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-holder-policies (holder principal))
  (default-to (list) (map-get? holder-policies holder))
)

(define-read-only (get-payout (policy-id uint) (payout-id uint))
  (map-get? payouts { policy-id: policy-id, payout-id: payout-id })
)

(define-read-only (get-payout-count (policy-id uint))
  (default-to u0 (map-get? policy-payout-count policy-id))
)

(define-read-only (get-claim-trigger (location (string-ascii 50)) (date uint))
  (map-get? claim-triggers { location: location, date: date })
)

(define-read-only (get-admin)
  (var-get admin)
)

(define-read-only (get-total-policies)
  (var-get total-policies)
)

(define-read-only (get-active-policies)
  (var-get active-policies)
)

(define-read-only (get-total-payouts)
  (var-get total-payouts)
)

(define-read-only (get-total-payout-amount)
  (var-get total-payout-amount)
)

(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

;; Determine payout tier and amount based on severity
(define-read-only (calculate-payout-tier (severity-score uint))
  (if (>= severity-score tier4-threshold)
    { tier: "tier4", base-amount: tier4-payout }
    (if (>= severity-score tier3-threshold)
      { tier: "tier3", base-amount: tier3-payout }
      (if (>= severity-score tier2-threshold)
        { tier: "tier2", base-amount: tier2-payout }
        (if (>= severity-score tier1-threshold)
          { tier: "tier1", base-amount: tier1-payout }
          { tier: "none", base-amount: u0 }
        )
      )
    )
  )
)

;; Check if severity meets minimum threshold
(define-read-only (meets-payout-threshold (severity-score uint))
  (>= severity-score tier1-threshold)
)

;; Calculate final payout with vulnerability scaling
(define-read-only (calculate-final-payout (base-payout uint) (vuln-multiplier uint))
  (/ (* base-payout vuln-multiplier) u100)
)

;; Check if policy is valid and active
(define-read-only (is-policy-active (policy-id uint) (current-date uint))
  (match (map-get? policies { policy-id: policy-id })
    policy
      (and 
        (get active policy)
        (>= current-date (get start-date policy))
        (<= current-date (get end-date policy))
      )
    false
  )
)

;; Public functions

;; Create new insurance policy
(define-public (create-policy
  (holder principal)
  (location (string-ascii 50))
  (coverage-amount uint)
  (premium uint)
  (duration-blocks uint)
)
  (let
    (
      (policy-id (+ (var-get total-policies) u1))
      (start-date stacks-block-height)
      (end-date (+ stacks-block-height duration-blocks))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (>= coverage-amount min-coverage-amount) err-invalid-amount)
    (asserts! (<= coverage-amount max-coverage-amount) err-invalid-amount)
    (asserts! (>= premium min-premium) err-invalid-amount)
    
    ;; Create policy
    (map-set policies { policy-id: policy-id } {
      holder: holder,
      location: location,
      coverage-amount: coverage-amount,
      premium-paid: premium,
      start-date: start-date,
      end-date: end-date,
      active: true,
      claims-count: u0,
      total-claimed: u0,
      created-at: stacks-block-height
    })
    
    ;; Add to holder's policy list
    (let
      (
        (existing-policies (get-holder-policies holder))
      )
      (map-set holder-policies holder (unwrap-panic (as-max-len? (append existing-policies policy-id) u20)))
    )
    
    ;; Update counters
    (var-set total-policies policy-id)
    (var-set active-policies (+ (var-get active-policies) u1))
    (var-set contract-balance (+ (var-get contract-balance) premium))
    
    (ok policy-id)
  )
)

;; Deactivate policy
(define-public (deactivate-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (get active policy) err-policy-inactive)
    
    (map-set policies { policy-id: policy-id }
      (merge policy { active: false })
    )
    
    (var-set active-policies (- (var-get active-policies) u1))
    (ok true)
  )
)

;; Record claim trigger for location
(define-public (trigger-claim
  (location (string-ascii 50))
  (date uint)
  (severity-score uint)
)
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (meets-payout-threshold severity-score) err-threshold-not-met)
    (asserts! (is-none (map-get? claim-triggers { location: location, date: date })) err-payout-exists)
    
    (map-set claim-triggers { location: location, date: date } {
      severity-score: severity-score,
      triggered: true,
      triggered-at: stacks-block-height,
      policies-eligible: u0  ;; Will be updated as claims are processed
    })
    
    (ok true)
  )
)

;; Process payout for a policy
(define-public (process-payout
  (policy-id uint)
  (event-date uint)
  (severity-score uint)
  (vuln-multiplier uint)
)
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) err-policy-not-found))
      (payout-count (get-payout-count policy-id))
      (new-payout-id (+ payout-count u1))
      (tier-info (calculate-payout-tier severity-score))
      (base-amount (get base-amount tier-info))
      (final-amount (calculate-final-payout base-amount vuln-multiplier))
      (capped-amount (if (> final-amount (get coverage-amount policy))
                       (get coverage-amount policy)
                       final-amount))
    )
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (get active policy) err-policy-inactive)
    (asserts! (is-policy-active policy-id event-date) err-policy-inactive)
    (asserts! (meets-payout-threshold severity-score) err-threshold-not-met)
    (asserts! (>= (var-get contract-balance) capped-amount) err-insufficient-funds)
    
    ;; Record payout
    (map-set payouts { policy-id: policy-id, payout-id: new-payout-id } {
      event-date: event-date,
      severity-score: severity-score,
      base-payout: base-amount,
      vulnerability-multiplier: vuln-multiplier,
      final-payout: capped-amount,
      tier: (get tier tier-info),
      paid: true,
      paid-at: stacks-block-height
    })
    
    ;; Update policy
    (map-set policies { policy-id: policy-id } (merge policy {
      claims-count: (+ (get claims-count policy) u1),
      total-claimed: (+ (get total-claimed policy) capped-amount)
    }))
    
    ;; Update counters
    (map-set policy-payout-count policy-id new-payout-id)
    (var-set total-payouts (+ (var-get total-payouts) u1))
    (var-set total-payout-amount (+ (var-get total-payout-amount) capped-amount))
    (var-set contract-balance (- (var-get contract-balance) capped-amount))
    
    ;; Execute payout transfer
    (try! (as-contract (stx-transfer? capped-amount tx-sender (get holder policy))))
    
    (ok capped-amount)
  )
)

;; Fund contract (for demo purposes - in production would use proper funding mechanism)
(define-public (fund-contract (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok true)
  )
)

;; Withdraw funds (admin only)
(define-public (withdraw-funds (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (asserts! (<= amount (var-get contract-balance)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set contract-balance (- (var-get contract-balance) amount))
    (ok true)
  )
)

;; Transfer admin rights
(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) err-owner-only)
    (var-set admin new-admin)
    (ok true)
  )
)

;; title: excess-heat-payouts
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


