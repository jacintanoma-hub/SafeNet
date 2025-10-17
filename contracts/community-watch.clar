;; SafeNet Community Watch Contract
;; Decentralized neighborhood watch system with token incentives

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-insufficient-stake (err u205))
(define-constant err-already-verified (err u206))
(define-constant err-cannot-verify-own (err u207))
(define-constant err-report-closed (err u208))
(define-constant err-token-transfer-failed (err u209))

;; Token economics constants
(define-constant watcher-stake-amount u100000000) ;; 100 SAFE tokens (with 6 decimals)
(define-constant report-reward u10000000) ;; 10 SAFE tokens
(define-constant verification-reward u5000000) ;; 5 SAFE tokens
(define-constant false-report-penalty u20000000) ;; 20 SAFE tokens
(define-constant min-verifications-required u2) ;; Minimum verifications needed

;; Data variables
(define-data-var next-report-id uint u1)
(define-data-var total-watchers uint u0)
(define-data-var total-reports uint u0)
(define-data-var contract-paused bool false)

;; Data structures

;; Community watcher information
(define-map watchers 
  principal 
  {
    registered-at: uint,
    stake-amount: uint,
    reports-submitted: uint,
    verifications-completed: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Incident reports
(define-map reports 
  uint 
  {
    reporter: principal,
    location: (string-ascii 100),
    description: (string-ascii 500),
    incident-type: uint, ;; 1=suspicious, 2=emergency, 3=maintenance, 4=other
    timestamp: uint,
    verification-count: uint,
    verified: bool,
    reward-paid: bool,
    status: uint ;; 1=pending, 2=verified, 3=rejected, 4=disputed
  }
)

;; Report verifications tracking
(define-map report-verifications 
  {report-id: uint, verifier: principal}
  {verified: bool, timestamp: uint}
)

;; Neighborhood statistics
(define-map neighborhood-stats
  (string-ascii 100)
  {
    total-reports: uint,
    verified-reports: uint,
    active-watchers: uint,
    safety-score: uint
  }
)

;; Read-only functions

;; Get watcher information
(define-read-only (get-watcher (watcher principal))
  (map-get? watchers watcher)
)

;; Get report information
(define-read-only (get-report (report-id uint))
  (map-get? reports report-id)
)

;; Check if user is registered watcher
(define-read-only (is-registered-watcher (user principal))
  (match (map-get? watchers user)
    watcher-info (get is-active watcher-info)
    false
  )
)

;; Get verification for report by specific verifier
(define-read-only (get-verification (report-id uint) (verifier principal))
  (map-get? report-verifications {report-id: report-id, verifier: verifier})
)

;; Get next report ID
(define-read-only (get-next-report-id)
  (var-get next-report-id)
)

;; Get total statistics
(define-read-only (get-total-stats)
  {
    total-watchers: (var-get total-watchers),
    total-reports: (var-get total-reports),
    contract-paused: (var-get contract-paused)
  }
)

;; Get neighborhood statistics
(define-read-only (get-neighborhood-stats (location (string-ascii 100)))
  (map-get? neighborhood-stats location)
)

;; Check if contract is paused
(define-read-only (is-paused)
  (var-get contract-paused)
)

;; Public functions

;; Register as a community watcher (requires staking SAFE tokens)
(define-public (register-watcher)
  (let 
    (
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    ;; Check if already registered
    (asserts! (is-none (map-get? watchers caller)) err-already-exists)
    ;; Note: In production, this would transfer stake from caller to contract
    ;; (try! (contract-call? .safe-token transfer watcher-stake-amount caller (as-contract tx-sender) none))
    ;; Register the watcher
    (map-set watchers caller {
      registered-at: current-block,
      stake-amount: watcher-stake-amount,
      reports-submitted: u0,
      verifications-completed: u0,
      reputation-score: u100, ;; Starting reputation
      is-active: true
    })
    ;; Update total watchers count
    (var-set total-watchers (+ (var-get total-watchers) u1))
    ;; Print registration event
    (print {action: "watcher-registered", watcher: caller, stake: watcher-stake-amount})
    (ok true)
  )
)

;; Submit an incident report
(define-public (submit-report (location (string-ascii 100)) (description (string-ascii 500)) (incident-type uint))
  (let 
    (
      (caller tx-sender)
      (report-id (var-get next-report-id))
      (current-block stacks-block-height)
    )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    ;; Validate incident type
    (asserts! (and (>= incident-type u1) (<= incident-type u4)) err-invalid-input)
    ;; Validate input lengths
    (asserts! (and (> (len location) u0) (> (len description) u0)) err-invalid-input)
    ;; Create the report
    (map-set reports report-id {
      reporter: caller,
      location: location,
      description: description,
      incident-type: incident-type,
      timestamp: current-block,
      verification-count: u0,
      verified: false,
      reward-paid: false,
      status: u1 ;; pending
    })
    ;; Update next report ID
    (var-set next-report-id (+ report-id u1))
    ;; Update total reports count
    (var-set total-reports (+ (var-get total-reports) u1))
    ;; Update reporter's stats if they're a registered watcher
    (match (map-get? watchers caller)
      watcher-info 
      (map-set watchers caller (merge watcher-info {reports-submitted: (+ (get reports-submitted watcher-info) u1)}))
      true ;; Not a watcher, that's okay
    )
    ;; Update neighborhood stats
    (update-neighborhood-stats location u1 false)
    ;; Print report event
    (print {action: "report-submitted", report-id: report-id, reporter: caller, location: location, incident-type: incident-type})
    (ok report-id)
  )
)

;; Verify a report (only registered watchers)
(define-public (verify-report (report-id uint) (verified bool))
  (let 
    (
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    ;; Check if caller is registered watcher
    (asserts! (is-registered-watcher caller) err-unauthorized)
    ;; Get report information
    (match (map-get? reports report-id)
      report-info
      (begin
        ;; Check report exists and is not closed
        (asserts! (is-eq (get status report-info) u1) err-report-closed)
        ;; Check watcher is not verifying their own report
        (asserts! (not (is-eq caller (get reporter report-info))) err-cannot-verify-own)
        ;; Check if already verified by this watcher
        (asserts! (is-none (map-get? report-verifications {report-id: report-id, verifier: caller})) err-already-verified)
        ;; Record the verification
        (map-set report-verifications 
          {report-id: report-id, verifier: caller}
          {verified: verified, timestamp: current-block}
        )
        ;; Update verification count and watcher stats
        (let ((new-verification-count (+ (get verification-count report-info) u1)))
          ;; Update report verification count
          (map-set reports report-id (merge report-info {verification-count: new-verification-count}))
          ;; Update verifier's stats
          (match (map-get? watchers caller)
            watcher-info
            (map-set watchers caller (merge watcher-info {verifications-completed: (+ (get verifications-completed watcher-info) u1)}))
            false ;; Should not happen since we checked is-registered-watcher
          )
          ;; Check if report has enough verifications to be considered verified
          (if (>= new-verification-count min-verifications-required)
            (finalize-report-verification report-id)
            (ok true)
          )
        )
      )
      err-not-found
    )
  )
)

;; Internal function to finalize report verification and distribute rewards
(define-private (finalize-report-verification (report-id uint))
  (match (map-get? reports report-id)
    report-info
    (let 
      (
        (verification-results (get-report-verification-results report-id))
        (verified-count (get verified-count verification-results))
        (total-verifications (get verification-count report-info))
        (is-report-verified (> verified-count (/ total-verifications u2))) ;; Majority rule
      )
      (begin
        ;; Update report status
        (map-set reports report-id (merge report-info {
          verified: is-report-verified,
          status: (if is-report-verified u2 u3), ;; 2=verified, 3=rejected
          reward-paid: true
        }))
        ;; Update neighborhood stats if verified
        (if is-report-verified
          (update-neighborhood-stats (get location report-info) u0 true)
          true
        )
        ;; Print appropriate event
        (print (if is-report-verified
          {action: "report-verified", report-id: report-id, verified: true}
          {action: "report-rejected", report-id: report-id, verified: false}
        ))
        (ok is-report-verified)
      )
    )
    err-not-found
  )
)

;; Internal function to get verification results for a report
(define-private (get-report-verification-results (report-id uint))
  (fold count-verifications (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {report-id: report-id, verified-count: u0, total-count: u0})
)

;; Helper function for folding verification counts
(define-private (count-verifications (verifier-index uint) (acc {report-id: uint, verified-count: uint, total-count: uint}))
  ;; This is a simplified version - in a real implementation, you'd iterate through actual verifiers
  acc
)

;; Internal function to reward verifiers who voted correctly
(define-private (reward-correct-verifiers (report-id uint) (correct-verdict bool))
  ;; Simplified reward distribution - in practice, you'd iterate through all verifiers
  (ok true)
)

;; Internal function to update neighborhood statistics
(define-private (update-neighborhood-stats (location (string-ascii 100)) (new-report uint) (verified bool))
  (let 
    (
      (current-stats (default-to {total-reports: u0, verified-reports: u0, active-watchers: u0, safety-score: u50} (map-get? neighborhood-stats location)))
      (new-total (+ (get total-reports current-stats) new-report))
      (new-verified (if verified (+ (get verified-reports current-stats) u1) (get verified-reports current-stats)))
      (new-safety-score (if (> new-total u0) (/ (* new-verified u100) new-total) u50))
    )
    (map-set neighborhood-stats location {
      total-reports: new-total,
      verified-reports: new-verified,
      active-watchers: (get active-watchers current-stats),
      safety-score: new-safety-score
    })
  )
)

;; Withdraw stake and unregister as watcher
(define-public (unregister-watcher)
  (let 
    (
      (caller tx-sender)
    )
    ;; Check if registered
    (match (map-get? watchers caller)
      watcher-info
      (begin
        ;; Check if active
        (asserts! (get is-active watcher-info) err-not-found)
        ;; Deactivate watcher
        (map-set watchers caller (merge watcher-info {is-active: false}))
        ;; Note: In production, this would return the stake
        ;; (try! (as-contract (contract-call? .safe-token transfer (get stake-amount watcher-info) tx-sender caller none)))
        ;; Update total watchers count
        (var-set total-watchers (- (var-get total-watchers) u1))
        ;; Print event
        (print {action: "watcher-unregistered", watcher: caller})
        (ok true)
      )
      err-not-found
    )
  )
)

;; Admin functions (only contract owner)

;; Pause/unpause contract
(define-public (set-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-paused paused))
  )
)

;; Emergency function to resolve disputed reports
(define-public (admin-resolve-report (report-id uint) (verified bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? reports report-id)
      report-info
      (begin
        (map-set reports report-id (merge report-info {
          verified: verified,
          status: u4 ;; disputed/admin resolved
        }))
        (print {action: "admin-resolved", report-id: report-id, verified: verified})
        (ok true)
      )
      err-not-found
    )
  )
)

;; title: community-watch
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

