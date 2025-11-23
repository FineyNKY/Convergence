;; Convergence - Bitcoin-Powered Protocol for Decentralized Coordination and Collective Decision-Making
;; A smart contract for transparent governance with initiative tracking and collaborative consensus

;; Constants
(define-constant CONVERGENCE-MODERATOR tx-sender)
(define-constant INITIATIVE-DURATION u1008) ;; ~7 days in blocks
(define-constant MIN-STAKEHOLDER-LOCK u1000000) ;; Minimum tokens to submit initiative
(define-constant ERR-PERMISSION-DENIED (err u100))
(define-constant ERR-INITIATIVE-NOT-FOUND (err u101))
(define-constant ERR-DURATION-EXPIRED (err u102))
(define-constant ERR-STAKEHOLDER-ALREADY-ACTED (err u103))
(define-constant ERR-INSUFFICIENT-STAKEHOLDER-LOCK (err u104))
(define-constant ERR-INVALID-INITIATIVE-CLASS (err u105))

;; Data Maps
(define-map governance-initiatives
  { initiative-id: uint }
  {
    creator: principal,
    initiative-name: (string-ascii 256),
    initiative-details: (string-ascii 1024),
    support-total: uint,
    opposition-total: uint,
    created-block: uint,
    deadline-block: uint,
    initiative-outcome: (string-ascii 16),
    initiative-class: (string-ascii 32),
    extra-info: (optional (buff 256))
  }
)

(define-map stakeholder-actions
  { initiative-id: uint, stakeholder: principal }
  { action-stance: (string-ascii 8), action-weight: uint }
)

(define-map stakeholder-locks
  { stakeholder: principal }
  { locked-amount: uint, locked-at: uint }
)

(define-map convergence-pool
  { pool-holder: principal }
  { pool-total: uint }
)

;; Data Variables
(define-data-var initiative-count uint u0)
(define-data-var aggregate-locked uint u0)

;; Get next initiative ID
(define-private (get-next-initiative-id)
  (let ((count (var-get initiative-count)))
    (var-set initiative-count (+ count u1))
    count
  )
)

;; Submit a new governance initiative
(define-public (submit-governance-initiative (name (string-ascii 256)) (details (string-ascii 1024)) (class (string-ascii 32)))
  (let (
    (creator-lock (default-to u0 (get locked-amount (map-get? stakeholder-locks { stakeholder: tx-sender }))))
    (init-id (get-next-initiative-id))
    (deadline (+ burn-block-height INITIATIVE-DURATION))
  )
    (asserts! (>= creator-lock MIN-STAKEHOLDER-LOCK) ERR-INSUFFICIENT-STAKEHOLDER-LOCK)
    (asserts! (or (is-eq class "community-grant") (is-eq class "development-fund") (is-eq class "ecosystem-support")) ERR-INVALID-INITIATIVE-CLASS)
    (map-insert governance-initiatives
      { initiative-id: init-id }
      {
        creator: tx-sender,
        initiative-name: name,
        initiative-details: details,
        support-total: u0,
        opposition-total: u0,
        created-block: burn-block-height,
        deadline-block: deadline,
        initiative-outcome: "pending",
        initiative-class: class,
        extra-info: none
      }
    )
    (ok init-id)
  )
)

;; Register stakeholder lock
(define-public (register-stakeholder-lock (amount uint))
  (let ((existing-lock (default-to u0 (get locked-amount (map-get? stakeholder-locks { stakeholder: tx-sender })))))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set stakeholder-locks
      { stakeholder: tx-sender }
      { locked-amount: (+ existing-lock amount), locked-at: burn-block-height }
    )
    (var-set aggregate-locked (+ (var-get aggregate-locked) amount))
    (ok true)
  )
)

;; Take action on a governance initiative
(define-public (take-action (initiative-id uint) (action-stance (string-ascii 8)))
  (let (
    (initiative (unwrap! (map-get? governance-initiatives { initiative-id: initiative-id }) ERR-INITIATIVE-NOT-FOUND))
    (stakeholder-lock (default-to u0 (get locked-amount (map-get? stakeholder-locks { stakeholder: tx-sender }))))
    (previous-action (map-get? stakeholder-actions { initiative-id: initiative-id, stakeholder: tx-sender }))
  )
    (asserts! (is-eq (get initiative-outcome initiative) "pending") ERR-DURATION-EXPIRED)
    (asserts! (< burn-block-height (get deadline-block initiative)) ERR-DURATION-EXPIRED)
    (asserts! (is-none previous-action) ERR-STAKEHOLDER-ALREADY-ACTED)
    (asserts! (> stakeholder-lock u0) ERR-INSUFFICIENT-STAKEHOLDER-LOCK)
    (asserts! (or (is-eq action-stance "endorse") (is-eq action-stance "reject")) ERR-INITIATIVE-NOT-FOUND)
    
    (if (is-eq action-stance "endorse")
      (map-set governance-initiatives
        { initiative-id: initiative-id }
        (merge initiative { support-total: (+ (get support-total initiative) stakeholder-lock) })
      )
      (map-set governance-initiatives
        { initiative-id: initiative-id }
        (merge initiative { opposition-total: (+ (get opposition-total initiative) stakeholder-lock) })
      )
    )
    
    (map-insert stakeholder-actions
      { initiative-id: initiative-id, stakeholder: tx-sender }
      { action-stance: action-stance, action-weight: stakeholder-lock }
    )
    (ok true)
  )
)

;; Finalize governance initiative duration
(define-public (finalize-initiative-duration (initiative-id uint))
  (let ((initiative (unwrap! (map-get? governance-initiatives { initiative-id: initiative-id }) ERR-INITIATIVE-NOT-FOUND)))
    (asserts! (>= burn-block-height (get deadline-block initiative)) ERR-DURATION-EXPIRED)
    (asserts! (is-eq (get initiative-outcome initiative) "pending") ERR-INITIATIVE-NOT-FOUND)
    
    (if (> (get support-total initiative) (get opposition-total initiative))
      (map-set governance-initiatives
        { initiative-id: initiative-id }
        (merge initiative { initiative-outcome: "adopted" })
      )
      (map-set governance-initiatives
        { initiative-id: initiative-id }
        (merge initiative { initiative-outcome: "declined" })
      )
    )
    (ok true)
  )
)

;; Withdraw stakeholder lock
(define-public (withdraw-stakeholder-lock (amount uint))
  (let ((lock-record (unwrap! (map-get? stakeholder-locks { stakeholder: tx-sender }) ERR-INSUFFICIENT-STAKEHOLDER-LOCK)))
    (asserts! (>= (get locked-amount lock-record) amount) ERR-INSUFFICIENT-STAKEHOLDER-LOCK)
    (try! (as-contract (stx-transfer? amount tx-sender (as-contract tx-sender))))
    (map-set stakeholder-locks
      { stakeholder: tx-sender }
      { locked-amount: (- (get locked-amount lock-record) amount), locked-at: (get locked-at lock-record) }
    )
    (var-set aggregate-locked (- (var-get aggregate-locked) amount))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-initiative-info (initiative-id uint))
  (map-get? governance-initiatives { initiative-id: initiative-id })
)

(define-read-only (get-stakeholder-action (initiative-id uint) (stakeholder principal))
  (map-get? stakeholder-actions { initiative-id: initiative-id, stakeholder: stakeholder })
)

(define-read-only (get-stakeholder-lock (stakeholder principal))
  (map-get? stakeholder-locks { stakeholder: stakeholder })
)

(define-read-only (get-aggregate-locked)
  (var-get aggregate-locked)
)

(define-read-only (get-total-initiatives)
  (var-get initiative-count)
)