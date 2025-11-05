;; Pager Duty Denial Filter Contract
;; Classifies incidents as vibes until sunrise - intelligent alert filtering system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-severity (err u101))
(define-constant err-invalid-time (err u102))
(define-constant err-alert-not-found (err u103))
(define-constant err-already-snoozed (err u104))
(define-constant err-invalid-duration (err u105))

;; Severity levels
(define-constant severity-p0 u0)
(define-constant severity-p1 u1)
(define-constant severity-p2 u2)
(define-constant severity-p3 u3)
(define-constant severity-p4 u4)

;; Time windows (in block heights for simplicity)
(define-constant business-hours-start u9)
(define-constant business-hours-end u17)
(define-constant max-snooze-duration u144) ;; ~24 hours in blocks

;; Data Variables
(define-data-var alert-counter uint u0)
(define-data-var total-alerts-processed uint u0)
(define-data-var total-alerts-snoozed uint u0)
(define-data-var alert-threshold uint u10)

;; Data Maps
(define-map alerts
  { alert-id: uint }
  {
    severity: uint,
    timestamp: uint,
    description: (string-ascii 256),
    is-snoozed: bool,
    snooze-until: uint,
    created-by: principal,
    processed: bool
  }
)

(define-map alert-history
  { principal: principal }
  {
    total-created: uint,
    total-snoozed: uint,
    last-alert-time: uint
  }
)

(define-map severity-rules
  { severity: uint }
  {
    auto-snooze-enabled: bool,
    business-hours-only: bool,
    min-snooze-duration: uint
  }
)

(define-map time-windows
  { window-id: uint }
  {
    start-hour: uint,
    end-hour: uint,
    enabled: bool,
    description: (string-ascii 128)
  }
)

;; Private Functions

(define-private (is-valid-severity (severity uint))
  (and (>= severity severity-p0) (<= severity severity-p4))
)

(define-private (is-business-hours (hour uint))
  (and (>= hour business-hours-start) (< hour business-hours-end))
)

(define-private (should-auto-snooze (severity uint) (current-hour uint))
  (let
    (
      (rule (default-to 
        { auto-snooze-enabled: false, business-hours-only: false, min-snooze-duration: u0 }
        (map-get? severity-rules { severity: severity })
      ))
    )
    (and
      (get auto-snooze-enabled rule)
      (or
        (not (get business-hours-only rule))
        (not (is-business-hours current-hour))
      )
    )
  )
)

(define-private (increment-alert-counter)
  (let
    ((current (var-get alert-counter)))
    (var-set alert-counter (+ current u1))
    current
  )
)

(define-private (update-user-history (user principal) (snoozed bool) (current-height uint))
  (let
    (
      (history (default-to
        { total-created: u0, total-snoozed: u0, last-alert-time: u0 }
        (map-get? alert-history { principal: user })
      ))
    )
    (map-set alert-history
      { principal: user }
      {
        total-created: (+ (get total-created history) u1),
        total-snoozed: (if snoozed (+ (get total-snoozed history) u1) (get total-snoozed history)),
        last-alert-time: current-height
      }
    )
  )
)

;; Public Functions

(define-public (create-alert (severity uint) (description (string-ascii 256)) (current-hour uint))
  (begin
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (and (>= current-hour u0) (<= current-hour u23)) err-invalid-time)
    (let
      (
        (alert-id (increment-alert-counter))
        (auto-snooze (should-auto-snooze severity current-hour))
      )
      (map-set alerts
        { alert-id: alert-id }
        {
          severity: severity,
          timestamp: u0,
          description: description,
          is-snoozed: auto-snooze,
          snooze-until: (if auto-snooze u72 u0),
          created-by: tx-sender,
          processed: false
        }
      )
      
      (update-user-history tx-sender auto-snooze u0)
      (var-set total-alerts-processed (+ (var-get total-alerts-processed) u1))
      (if auto-snooze
        (var-set total-alerts-snoozed (+ (var-get total-alerts-snoozed) u1))
        true
      )
      
      (ok { alert-id: alert-id, auto-snoozed: auto-snooze })
    )
  )
)

(define-public (snooze-alert (alert-id uint) (duration uint))
  (let
    (
      (alert (unwrap! (map-get? alerts { alert-id: alert-id }) err-alert-not-found))
    )
    (asserts! (is-eq (get created-by alert) tx-sender) err-owner-only)
    (asserts! (not (get is-snoozed alert)) err-already-snoozed)
    (asserts! (and (> duration u0) (<= duration max-snooze-duration)) err-invalid-duration)
    
    (map-set alerts
      { alert-id: alert-id }
      (merge alert {
        is-snoozed: true,
        snooze-until: duration
      })
    )
    
    (var-set total-alerts-snoozed (+ (var-get total-alerts-snoozed) u1))
    (ok true)
  )
)

(define-public (unsnooze-alert (alert-id uint))
  (let
    (
      (alert (unwrap! (map-get? alerts { alert-id: alert-id }) err-alert-not-found))
    )
    (asserts! (is-eq (get created-by alert) tx-sender) err-owner-only)
    (asserts! (get is-snoozed alert) err-alert-not-found)
    
    (map-set alerts
      { alert-id: alert-id }
      (merge alert {
        is-snoozed: false,
        snooze-until: u0
      })
    )
    
    (ok true)
  )
)

(define-public (process-alert (alert-id uint))
  (let
    (
      (alert (unwrap! (map-get? alerts { alert-id: alert-id }) err-alert-not-found))
    )
    (asserts! (is-eq (get created-by alert) tx-sender) err-owner-only)
    (asserts! (not (get processed alert)) err-alert-not-found)
    
    (map-set alerts
      { alert-id: alert-id }
      (merge alert { processed: true })
    )
    
    (ok true)
  )
)

(define-public (set-severity-rule (severity uint) (auto-snooze bool) (business-hours-only bool) (min-duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    
    (map-set severity-rules
      { severity: severity }
      {
        auto-snooze-enabled: auto-snooze,
        business-hours-only: business-hours-only,
        min-snooze-duration: min-duration
      }
    )
    
    (ok true)
  )
)

(define-public (set-time-window (window-id uint) (start uint) (end uint) (enabled bool) (description (string-ascii 128)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (< start u24) (< end u24) (< start end)) err-invalid-time)
    
    (map-set time-windows
      { window-id: window-id }
      {
        start-hour: start,
        end-hour: end,
        enabled: enabled,
        description: description
      }
    )
    
    (ok true)
  )
)

(define-public (set-alert-threshold (threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set alert-threshold threshold)
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-alert (alert-id uint))
  (ok (map-get? alerts { alert-id: alert-id }))
)

(define-read-only (get-user-history (user principal))
  (ok (map-get? alert-history { principal: user }))
)

(define-read-only (get-severity-rule (severity uint))
  (ok (map-get? severity-rules { severity: severity }))
)

(define-read-only (get-time-window (window-id uint))
  (ok (map-get? time-windows { window-id: window-id }))
)

(define-read-only (get-alert-stats)
  (ok {
    total-processed: (var-get total-alerts-processed),
    total-snoozed: (var-get total-alerts-snoozed),
    current-threshold: (var-get alert-threshold),
    current-alert-id: (var-get alert-counter)
  })
)

(define-read-only (is-alert-active (alert-id uint))
  (match (map-get? alerts { alert-id: alert-id })
    alert (ok (and
      (not (get processed alert))
      (not (get is-snoozed alert))
    ))
    (ok false)
  )
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: pager-duty-denial-filter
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

