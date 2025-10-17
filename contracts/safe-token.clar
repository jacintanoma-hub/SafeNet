;; SafeNet SAFE Token Contract
;; Fungible token for incentivizing community safety participation

;; Define the fungible token (1 billion max supply with 6 decimals = 1,000 SAFE)
(define-fungible-token safe-token u1000000000000)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-unauthorized (err u103))

;; Token parameters
(define-constant token-name "SafeNet Token")
(define-constant token-symbol "SAFE")
(define-constant token-decimals u6)
(define-constant initial-supply u1000000000000) ;; 1M tokens with 6 decimals

;; Data variables
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var contract-paused bool false)

;; Authorized minters (contracts that can mint tokens)
(define-map authorized-minters principal bool)

;; Initialize the contract
(begin
  ;; Mint initial supply to contract owner
  (unwrap-panic (ft-mint? safe-token initial-supply contract-owner))
  ;; Set contract owner as authorized minter
  (map-set authorized-minters contract-owner true)
)

;; Read-only functions

;; Get token name
(define-read-only (get-name)
  (ok token-name)
)

;; Get token symbol  
(define-read-only (get-symbol)
  (ok token-symbol)
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok token-decimals)
)

;; Get token balance for a principal
(define-read-only (get-balance (owner principal))
  (ok (ft-get-balance safe-token owner))
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply safe-token))
)

;; Get token URI
(define-read-only (get-token-uri)
  (ok (var-get token-uri))
)

;; Check if contract is paused
(define-read-only (is-paused)
  (var-get contract-paused)
)

;; Check if principal is authorized minter
(define-read-only (is-authorized-minter (minter principal))
  (default-to false (map-get? authorized-minters minter))
)

;; Public functions

;; Transfer tokens between principals
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    ;; Check sender authorization
    (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) err-unauthorized)
    ;; Check valid amount
    (asserts! (> amount u0) err-invalid-amount)
    ;; Perform transfer
    (try! (ft-transfer? safe-token amount sender recipient))
    ;; Print event
    (print {action: "transfer", amount: amount, sender: sender, recipient: recipient})
    (ok true)
  )
)

;; Mint tokens (only authorized minters)
(define-public (mint (amount uint) (recipient principal))
  (begin
    ;; Check authorization
    (asserts! (is-authorized-minter tx-sender) err-unauthorized)
    ;; Check valid amount
    (asserts! (> amount u0) err-invalid-amount)
    ;; Mint tokens
    (try! (ft-mint? safe-token amount recipient))
    ;; Print event
    (print {action: "mint", amount: amount, recipient: recipient})
    (ok true)
  )
)

;; Burn tokens from sender's balance
(define-public (burn (amount uint))
  (begin
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    ;; Check valid amount
    (asserts! (> amount u0) err-invalid-amount)
    ;; Burn tokens
    (try! (ft-burn? safe-token amount tx-sender))
    ;; Print event
    (print {action: "burn", amount: amount, sender: tx-sender})
    (ok true)
  )
)

;; Admin functions (only contract owner)

;; Add authorized minter
(define-public (add-authorized-minter (minter principal))
  (begin
    ;; Check owner authorization
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Add minter
    (ok (map-set authorized-minters minter true))
  )
)

;; Remove authorized minter
(define-public (remove-authorized-minter (minter principal))
  (begin
    ;; Check owner authorization
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Remove minter (but not contract owner)
    (asserts! (not (is-eq minter contract-owner)) err-unauthorized)
    ;; Remove minter
    (ok (map-set authorized-minters minter false))
  )
)

;; Set token URI
(define-public (set-token-uri (uri (optional (string-utf8 256))))
  (begin
    ;; Check owner authorization
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Set URI
    (ok (var-set token-uri uri))
  )
)

;; Pause/unpause contract
(define-public (set-paused (paused bool))
  (begin
    ;; Check owner authorization
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Set pause status
    (ok (var-set contract-paused paused))
  )
)

;; Emergency transfer (owner only, for contract upgrades)
(define-public (emergency-transfer (amount uint) (sender principal) (recipient principal))
  (begin
    ;; Check owner authorization
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Check valid amount
    (asserts! (> amount u0) err-invalid-amount)
    ;; Perform transfer
    (try! (ft-transfer? safe-token amount sender recipient))
    ;; Print event
    (print {action: "emergency-transfer", amount: amount, sender: sender, recipient: recipient})
    (ok true)
  )
)

;; title: safe-token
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

