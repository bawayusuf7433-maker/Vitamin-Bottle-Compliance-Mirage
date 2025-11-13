;; Expiration Date Pill Count Validator
;; A smart contract that tracks vitamin bottle purchases, monitors expiration dates,
;; and validates that bottles remain suspiciously full years after purchase.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-pill-count (err u103))
(define-constant err-bottle-expired (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-date (err u106))
(define-constant err-invalid-consumption (err u107))

;; Data Variables
(define-data-var bottle-count uint u0)
(define-data-var total-expired-bottles uint u0)
(define-data-var total-pills-wasted uint u0)

;; Data Maps
(define-map bottles
  { bottle-id: uint }
  {
    owner: principal,
    purchase-date: uint,
    expiration-date: uint,
    initial-pill-count: uint,
    current-pill-count: uint,
    bottle-name: (string-ascii 50),
    is-expired: bool,
    last-updated: uint
  }
)

(define-map user-bottles
  { user: principal }
  { bottle-ids: (list 100 uint) }
)

(define-map consumption-history
  { bottle-id: uint, consumption-id: uint }
  {
    timestamp: uint,
    pills-consumed: uint,
    user: principal
  }
)

(define-map bottle-consumption-count
  { bottle-id: uint }
  { count: uint }
)

;; Private Functions
(define-private (is-bottle-owner (bottle-id uint) (user principal))
  (match (map-get? bottles { bottle-id: bottle-id })
    bottle (is-eq (get owner bottle) user)
    false
  )
)

(define-private (calculate-compliance-rate (initial uint) (current uint))
  (if (> initial u0)
    (/ (* (- initial current) u100) initial)
    u0
  )
)

;; Public Functions

;; Register a new vitamin bottle purchase
(define-public (register-bottle 
  (bottle-name (string-ascii 50))
  (expiration-date uint)
  (initial-pill-count uint))
  (let
    (
      (new-bottle-id (+ (var-get bottle-count) u1))
    )
    (asserts! (> initial-pill-count u0) err-invalid-pill-count)
    (asserts! (> expiration-date stacks-block-height) err-invalid-date)
    
    (map-set bottles
      { bottle-id: new-bottle-id }
      {
        owner: tx-sender,
        purchase-date: stacks-block-height,
        expiration-date: expiration-date,
        initial-pill-count: initial-pill-count,
        current-pill-count: initial-pill-count,
        bottle-name: bottle-name,
        is-expired: false,
        last-updated: stacks-block-height
      }
    )
    
    (match (map-get? user-bottles { user: tx-sender })
      user-data
        (map-set user-bottles
          { user: tx-sender }
          { bottle-ids: (unwrap-panic (as-max-len? (append (get bottle-ids user-data) new-bottle-id) u100)) }
        )
      (map-set user-bottles
        { user: tx-sender }
        { bottle-ids: (list new-bottle-id) }
      )
    )
    
    (map-set bottle-consumption-count
      { bottle-id: new-bottle-id }
      { count: u0 }
    )
    
    (var-set bottle-count new-bottle-id)
    (ok new-bottle-id)
  )
)

;; Record pill consumption
(define-public (consume-pills (bottle-id uint) (pills-consumed uint))
  (let
    (
      (bottle (unwrap! (map-get? bottles { bottle-id: bottle-id }) err-not-found))
      (current-count (get current-pill-count bottle))
      (consumption-count (default-to { count: u0 } (map-get? bottle-consumption-count { bottle-id: bottle-id })))
      (new-consumption-id (+ (get count consumption-count) u1))
    )
    (asserts! (is-bottle-owner bottle-id tx-sender) err-unauthorized)
    (asserts! (<= pills-consumed current-count) err-invalid-consumption)
    (asserts! (> pills-consumed u0) err-invalid-consumption)
    
    (map-set bottles
      { bottle-id: bottle-id }
      (merge bottle {
        current-pill-count: (- current-count pills-consumed),
        last-updated: stacks-block-height
      })
    )
    
    (map-set consumption-history
      { bottle-id: bottle-id, consumption-id: new-consumption-id }
      {
        timestamp: stacks-block-height,
        pills-consumed: pills-consumed,
        user: tx-sender
      }
    )
    
    (map-set bottle-consumption-count
      { bottle-id: bottle-id }
      { count: new-consumption-id }
    )
    
    (ok true)
  )
)

;; Mark bottle as expired and calculate waste
(define-public (mark-expired (bottle-id uint))
  (let
    (
      (bottle (unwrap! (map-get? bottles { bottle-id: bottle-id }) err-not-found))
    )
    (asserts! (>= stacks-block-height (get expiration-date bottle)) err-invalid-date)
    (asserts! (not (get is-expired bottle)) err-bottle-expired)
    
    (map-set bottles
      { bottle-id: bottle-id }
      (merge bottle {
        is-expired: true,
        last-updated: stacks-block-height
      })
    )
    
    (var-set total-expired-bottles (+ (var-get total-expired-bottles) u1))
    (var-set total-pills-wasted (+ (var-get total-pills-wasted) (get current-pill-count bottle)))
    
    (ok (get current-pill-count bottle))
  )
)

;; Read-only Functions

;; Get bottle details
(define-read-only (get-bottle (bottle-id uint))
  (map-get? bottles { bottle-id: bottle-id })
)

;; Get user's bottles
(define-read-only (get-user-bottles (user principal))
  (map-get? user-bottles { user: user })
)

;; Get consumption history
(define-read-only (get-consumption-record (bottle-id uint) (consumption-id uint))
  (map-get? consumption-history { bottle-id: bottle-id, consumption-id: consumption-id })
)

;; Get bottle compliance rate (percentage consumed)
(define-read-only (get-compliance-rate (bottle-id uint))
  (match (map-get? bottles { bottle-id: bottle-id })
    bottle
      (ok (calculate-compliance-rate 
        (get initial-pill-count bottle)
        (get current-pill-count bottle)
      ))
    err-not-found
  )
)

;; Check if bottle is suspiciously full (>80% remaining after 6 months)
(define-read-only (is-suspiciously-full (bottle-id uint))
  (match (map-get? bottles { bottle-id: bottle-id })
    bottle
      (let
        (
          (age (- stacks-block-height (get purchase-date bottle)))
          (remaining-percentage (/ (* (get current-pill-count bottle) u100) (get initial-pill-count bottle)))
        )
        (ok (and (> age u4320) (> remaining-percentage u80)))
      )
    err-not-found
  )
)

;; Get total statistics
(define-read-only (get-global-stats)
  {
    total-bottles: (var-get bottle-count),
    total-expired: (var-get total-expired-bottles),
    total-pills-wasted: (var-get total-pills-wasted)
  }
)

;; Get bottle count
(define-read-only (get-bottle-count)
  (ok (var-get bottle-count))
)

;; Check if bottle is expired
(define-read-only (is-bottle-expired (bottle-id uint))
  (match (map-get? bottles { bottle-id: bottle-id })
    bottle (ok (or (get is-expired bottle) (>= stacks-block-height (get expiration-date bottle))))
    err-not-found
  )
)

;; title: expiration-date-pill-count-validator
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


