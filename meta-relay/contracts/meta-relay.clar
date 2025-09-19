;; Error constants
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_SIGNATURE (err u101))
(define-constant ERR_EXPIRED_NONCE (err u102))
(define-constant ERR_INSUFFICIENT_BALANCE (err u103))
(define-constant ERR_RELAYER_NOT_REGISTERED (err u104))
(define-constant ERR_INVALID_RECIPIENT (err u105))

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Data structures
(define-map relayers 
  { relayer: principal }
  { 
    is-active: bool,
    total-transactions: uint,
    reputation-score: uint
  }
)

(define-map user-nonces
  { user: principal }
  { nonce: uint }
)

(define-map meta-transaction-fees
  { tx-type: (string-ascii 32) }
  { fee-amount: uint }
)

(define-map user-credits
  { user: principal }
  { balance: uint }
)

;; Transaction counter for global tracking
(define-data-var transaction-counter uint u0)

;; Events
(define-map transaction-logs
  { tx-id: uint }
  {
    user: principal,
    relayer: principal,
    tx-type: (string-ascii 32),
    fee-paid: uint,
    block-height: uint
  }
)

;; Read-only functions
(define-read-only (get-relayer-info (relayer principal))
  (map-get? relayers { relayer: relayer })
)

(define-read-only (get-user-nonce (user principal))
  (default-to u0 (get nonce (map-get? user-nonces { user: user })))
)

(define-read-only (get-user-credits (user principal))
  (default-to u0 (get balance (map-get? user-credits { user: user })))
)

(define-read-only (get-transaction-fee (tx-type (string-ascii 32)))
  (get fee-amount (map-get? meta-transaction-fees { tx-type: tx-type }))
)

;; Admin functions
(define-public (register-relayer (relayer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set relayers 
      { relayer: relayer }
      { 
        is-active: true,
        total-transactions: u0,
        reputation-score: u100
      }
    )
    (ok true)
  )
)

(define-public (set-transaction-fee (tx-type (string-ascii 32)) (fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set meta-transaction-fees { tx-type: tx-type } { fee-amount: fee })
    (ok true)
  )
)

;; User functions
(define-public (deposit-credits (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set user-credits 
      { user: tx-sender }
      { balance: (+ (get-user-credits tx-sender) amount) }
    )
    (ok amount)
  )
)

;; Core meta-transaction function
(define-public (execute-meta-transaction 
  (user principal)
  (recipient principal) 
  (amount uint)
  (tx-type (string-ascii 32))
  (nonce uint)
  (signature (buff 65)))
  (let
    (
      (relayer-info (unwrap! (get-relayer-info tx-sender) ERR_RELAYER_NOT_REGISTERED))
      (current-nonce (get-user-nonce user))
      (tx-fee (unwrap! (get-transaction-fee tx-type) ERR_INVALID_RECIPIENT))
      (user-balance (get-user-credits user))
      (tx-id (+ (var-get transaction-counter) u1))
    )
    ;; Validate relayer is active
    (asserts! (get is-active relayer-info) ERR_RELAYER_NOT_REGISTERED)
    
    ;; Validate nonce
    (asserts! (is-eq nonce (+ current-nonce u1)) ERR_EXPIRED_NONCE)
    
    ;; Check user has sufficient credits
    (asserts! (>= user-balance (+ amount tx-fee)) ERR_INSUFFICIENT_BALANCE)
    
    ;; Update nonce
    (map-set user-nonces { user: user } { nonce: nonce })
    
    ;; Deduct amount and fee from user credits
    (map-set user-credits 
      { user: user }
      { balance: (- user-balance (+ amount tx-fee)) }
    )
    
    ;; Transfer amount to recipient
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    
    ;; Pay relayer fee
    (try! (as-contract (stx-transfer? tx-fee tx-sender tx-sender)))
    
    ;; Update relayer stats
    (map-set relayers
      { relayer: tx-sender }
      {
        is-active: true,
        total-transactions: (+ (get total-transactions relayer-info) u1),
        reputation-score: (get reputation-score relayer-info)
      }
    )
    
    ;; Log transaction
    (map-set transaction-logs
      { tx-id: tx-id }
      {
        user: user,
        relayer: tx-sender,
        tx-type: tx-type,
        fee-paid: tx-fee,
        block-height: block-height
      }
    )
    
    ;; Update counter
    (var-set transaction-counter tx-id)
    
    (ok tx-id)
  )
)