;; Runbook Russian Roulette Contract
;; Randomly selects a doc last updated three CTOs ago - intelligent runbook selection system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-runbook-not-found (err u201))
(define-constant err-invalid-weight (err u202))
(define-constant err-invalid-title (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-execution-failed (err u205))
(define-constant err-no-runbooks (err u206))

;; Max values
(define-constant max-runbooks u100)
(define-constant max-weight u1000)
(define-constant blocks-per-day u144)
(define-constant age-weight-multiplier u2)

;; Data Variables
(define-data-var runbook-counter uint u0)
(define-data-var total-executions uint u0)
(define-data-var total-successful-executions uint u0)
(define-data-var selection-seed uint u0)

;; Data Maps
(define-map runbooks
  { runbook-id: uint }
  {
    title: (string-ascii 256),
    description: (string-ascii 512),
    last-updated: uint,
    created-at: uint,
    execution-count: uint,
    success-count: uint,
    owner: principal,
    weight: uint,
    active: bool
  }
)

(define-map runbook-executions
  { execution-id: uint }
  {
    runbook-id: uint,
    executed-at: uint,
    executed-by: principal,
    success: bool,
    notes: (string-ascii 256)
  }
)

(define-map user-statistics
  { user: principal }
  {
    total-executions: uint,
    successful-executions: uint,
    runbooks-created: uint,
    last-execution-time: uint
  }
)

(define-map runbook-title-index
  { title-hash: (buff 32) }
  { runbook-id: uint }
)

;; Private Functions

(define-private (increment-runbook-counter)
  (let
    ((current (var-get runbook-counter)))
    (var-set runbook-counter (+ current u1))
    current
  )
)

(define-private (increment-execution-counter)
  (let
    ((current (var-get total-executions)))
    (var-set total-executions (+ current u1))
    current
  )
)

(define-private (calculate-age-weight (last-updated uint) (current-height uint))
  (let
    (
      (age-in-blocks (if (> current-height last-updated) (- current-height last-updated) u0))
      (age-in-days (/ age-in-blocks blocks-per-day))
    )
    ;; Older docs get higher weight (more likely to be selected)
    (if (> age-in-days u0)
      (* age-in-days age-weight-multiplier)
      u1
    )
  )
)

(define-private (get-pseudo-random-number (max-value uint) (current-height uint))
  (let
    (
      (seed (var-get selection-seed))
      (new-seed (+ (* seed u1103515245) u12345))
      (random-value (mod (+ new-seed current-height) max-value))
    )
    (var-set selection-seed new-seed)
    random-value
  )
)

(define-private (update-user-stats (user principal) (success bool) (current-height uint))
  (let
    (
      (stats (default-to
        { total-executions: u0, successful-executions: u0, runbooks-created: u0, last-execution-time: u0 }
        (map-get? user-statistics { user: user })
      ))
    )
    (map-set user-statistics
      { user: user }
      {
        total-executions: (+ (get total-executions stats) u1),
        successful-executions: (if success (+ (get successful-executions stats) u1) (get successful-executions stats)),
        runbooks-created: (get runbooks-created stats),
        last-execution-time: current-height
      }
    )
  )
)

(define-private (get-runbook-weight-with-height (runbook-id uint) (current-height uint))
  (match (map-get? runbooks { runbook-id: runbook-id })
    runbook (if (get active runbook)
      (* (get weight runbook) (calculate-age-weight (get last-updated runbook) current-height))
      u0
    )
    u0
  )
)

;; Public Functions

(define-public (create-runbook (title (string-ascii 256)) (description (string-ascii 512)) (weight uint))
  (let
    (
      (runbook-id (increment-runbook-counter))
      (title-hash (sha256 (unwrap-panic (to-consensus-buff? title))))
    )
    (asserts! (> (len title) u0) err-invalid-title)
    (asserts! (and (> weight u0) (<= weight max-weight)) err-invalid-weight)
    (asserts! (is-none (map-get? runbook-title-index { title-hash: title-hash })) err-already-exists)
    (asserts! (< runbook-id max-runbooks) err-no-runbooks)
    
    (map-set runbooks
      { runbook-id: runbook-id }
      {
        title: title,
        description: description,
        last-updated: u0,
        created-at: u0,
        execution-count: u0,
        success-count: u0,
        owner: tx-sender,
        weight: weight,
        active: true
      }
    )
    
    (map-set runbook-title-index
      { title-hash: title-hash }
      { runbook-id: runbook-id }
    )
    
    ;; Update user stats
    (let
      (
        (stats (default-to
          { total-executions: u0, successful-executions: u0, runbooks-created: u0, last-execution-time: u0 }
          (map-get? user-statistics { user: tx-sender })
        ))
      )
      (map-set user-statistics
        { user: tx-sender }
        (merge stats { runbooks-created: (+ (get runbooks-created stats) u1) })
      )
    )
    
    (ok { runbook-id: runbook-id })
  )
)

(define-public (update-runbook (runbook-id uint) (title (string-ascii 256)) (description (string-ascii 512)))
  (let
    (
      (runbook (unwrap! (map-get? runbooks { runbook-id: runbook-id }) err-runbook-not-found))
    )
    (asserts! (is-eq (get owner runbook) tx-sender) err-owner-only)
    (asserts! (> (len title) u0) err-invalid-title)
    
    (map-set runbooks
      { runbook-id: runbook-id }
      (merge runbook {
        title: title,
        description: description,
        last-updated: u1
      })
    )
    
    (ok true)
  )
)

(define-public (select-random-runbook)
  (let
    (
      (total-runbooks (var-get runbook-counter))
      (selected-id (if (> total-runbooks u0)
        (+ (get-pseudo-random-number total-runbooks u1) u1)
        u0
      ))
    )
    (asserts! (> total-runbooks u0) err-no-runbooks)
    (ok { runbook-id: selected-id })
  )
)

(define-public (execute-runbook (runbook-id uint) (success bool) (notes (string-ascii 256)))
  (let
    (
      (runbook (unwrap! (map-get? runbooks { runbook-id: runbook-id }) err-runbook-not-found))
      (execution-id (increment-execution-counter))
    )
    (asserts! (get active runbook) err-runbook-not-found)
    
    ;; Update runbook stats
    (map-set runbooks
      { runbook-id: runbook-id }
      (merge runbook {
        execution-count: (+ (get execution-count runbook) u1),
        success-count: (if success (+ (get success-count runbook) u1) (get success-count runbook))
      })
    )
    
    ;; Record execution
    (map-set runbook-executions
      { execution-id: execution-id }
      {
        runbook-id: runbook-id,
        executed-at: u0,
        executed-by: tx-sender,
        success: success,
        notes: notes
      }
    )
    
    ;; Update user stats
    (update-user-stats tx-sender success u0)
    
    ;; Update global stats
    (if success
      (var-set total-successful-executions (+ (var-get total-successful-executions) u1))
      true
    )
    
    (ok { execution-id: execution-id })
  )
)

(define-public (set-runbook-weight (runbook-id uint) (new-weight uint))
  (let
    (
      (runbook (unwrap! (map-get? runbooks { runbook-id: runbook-id }) err-runbook-not-found))
    )
    (asserts! (is-eq (get owner runbook) tx-sender) err-owner-only)
    (asserts! (and (> new-weight u0) (<= new-weight max-weight)) err-invalid-weight)
    
    (map-set runbooks
      { runbook-id: runbook-id }
      (merge runbook { weight: new-weight })
    )
    
    (ok true)
  )
)

(define-public (toggle-runbook-status (runbook-id uint))
  (let
    (
      (runbook (unwrap! (map-get? runbooks { runbook-id: runbook-id }) err-runbook-not-found))
    )
    (asserts! (is-eq (get owner runbook) tx-sender) err-owner-only)
    
    (map-set runbooks
      { runbook-id: runbook-id }
      (merge runbook { active: (not (get active runbook)) })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-runbook (runbook-id uint))
  (ok (map-get? runbooks { runbook-id: runbook-id }))
)

(define-read-only (get-execution (execution-id uint))
  (ok (map-get? runbook-executions { execution-id: execution-id }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-runbook-stats (runbook-id uint))
  (match (map-get? runbooks { runbook-id: runbook-id })
    runbook (ok {
      execution-count: (get execution-count runbook),
      success-count: (get success-count runbook),
      success-rate: (if (> (get execution-count runbook) u0)
        (/ (* (get success-count runbook) u100) (get execution-count runbook))
        u0
      ),
      age-in-blocks: u0,
      effective-weight: (get-runbook-weight-with-height runbook-id u1)
    })
    err-runbook-not-found
  )
)

(define-read-only (get-global-stats)
  (ok {
    total-runbooks: (var-get runbook-counter),
    total-executions: (var-get total-executions),
    total-successful: (var-get total-successful-executions),
    success-rate: (if (> (var-get total-executions) u0)
      (/ (* (var-get total-successful-executions) u100) (var-get total-executions))
      u0
    )
  })
)

(define-read-only (get-runbook-age (runbook-id uint))
  (match (map-get? runbooks { runbook-id: runbook-id })
    runbook (ok {
      blocks-since-update: u0,
      days-since-update: u0,
      age-weight: (calculate-age-weight (get last-updated runbook) u1)
    })
    err-runbook-not-found
  )
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: runbook-russian-roulette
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

