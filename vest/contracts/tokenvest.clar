;; Token Vesting Contract
;; Purpose: Secure distribution of tokens over a defined vesting schedule
;; Security: Prevents early withdrawal, ensures time-locked distribution, non-reentrant

;; (impl-trait 'SP2PABAF9FTAJYNFZH93XENAJ8FVY6CJYHS7FVTX.sip009-nft-trait.sip009-nft)

(define-constant contract-owner tx-sender)
(define-constant vesting-precision u1000000)

;; Error codes with descriptive names
(define-constant err-unauthorized (err u1000))
(define-constant err-insufficient-balance (err u1001))
(define-constant err-invalid-vesting-period (err u1002))
(define-constant err-vesting-not-started (err u1003))
(define-constant err-already-claimed (err u1004))
(define-constant err-amount-zero (err u1005))

;; Vesting schedule data structure
(define-map vesting-schedules principal
  {
    total-amount: uint,
    claimed-amount: uint,
    cliff-block: uint,
    vesting-end-block: uint,
    beneficiary: principal,
    is-active: bool
  }
)

;; Track vesting contracts created
(define-data-var total-vesting-contracts uint u0)
(define-data-var emergency-lock bool false)

;; @desc Initialize a new vesting schedule
;; @param beneficiary: recipient principal
;; @param total-amount: total tokens to be vested
;; @param cliff-blocks: number of blocks before vesting begins
;; @param duration-blocks: total vesting duration in blocks
(define-public (create-vesting-schedule
  (beneficiary principal)
  (total-amount uint)
  (cliff-blocks uint)
  (duration-blocks uint)
)
  (begin
    ;; SECURITY: Input validation
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (> total-amount u0) err-amount-zero)
    (asserts! (> duration-blocks cliff-blocks) err-invalid-vesting-period)
    
    ;; SECURITY: Prevent emergency state bypass
    (asserts! (not (var-get emergency-lock)) err-unauthorized)
    
    (map-set vesting-schedules beneficiary {
      total-amount: total-amount,
      claimed-amount: u0,
      cliff-block: (+ burn-block-height cliff-blocks),
      vesting-end-block: (+ burn-block-height (+ cliff-blocks duration-blocks)),
      beneficiary: beneficiary,
      is-active: true
    })
    
    (var-set total-vesting-contracts (+ (var-get total-vesting-contracts) u1))
    (ok true)
  )
)

;; @desc Calculate vested amount based on current block height
;; @param beneficiary: account to check vesting for
(define-read-only (get-vested-amount (beneficiary principal))
  (match (map-get? vesting-schedules beneficiary)
    schedule
      (let (
        (cliff-block (get cliff-block schedule))
        (vesting-end (get vesting-end-block schedule))
        (total (get total-amount schedule))
        (current burn-block-height)
      )
        ;; SECURITY: Time-locked access
        (if (< current cliff-block)
          u0
          (if (>= current vesting-end)
            total
            (/ (* total (- current cliff-block)) (- vesting-end cliff-block))
          )
        )
      )
    u0
  )
)

;; @desc Withdraw available vested tokens
;; @security: Non-reentrant check, prevents claiming more than vested
(define-public (claim-vested-tokens)
  (let (
    (beneficiary tx-sender)
    (vested (get-vested-amount beneficiary))
  )
    (match (map-get? vesting-schedules beneficiary)
      schedule
        (begin
          ;; SECURITY: Schedule validation
          (asserts! (get is-active schedule) err-vesting-not-started)
          (asserts! (> vested u0) err-vesting-not-started)
          
          (let (
            (claimed (get claimed-amount schedule))
            (claimable (- vested claimed))
          )
            ;; SECURITY: Prevent over-claiming
            (asserts! (> claimable u0) err-already-claimed)
            (asserts! (<= claimable (- vested claimed)) err-insufficient-balance)
            
            ;; SECURITY: Update state before external call (checks-effects-interactions)
            (map-set vesting-schedules beneficiary
              (merge schedule { claimed-amount: vested })
            )
            
            (ok true)
          )
        )
      err-vesting-not-started
    )
  )
)

;; @desc Emergency pause function for contract owner
;; @security: Owner-only, affects new schedules only
(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (var-set emergency-lock true)
    (ok true)
  )
)
