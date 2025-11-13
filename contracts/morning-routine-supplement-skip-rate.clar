;; Morning Routine Supplement Skip Rate
;; A smart contract that tracks daily supplement intentions and calculates the
;; conversion rate of "I'll take them tonight" to "never".

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-recorded (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-date (err u205))
(define-constant err-no-history (err u206))

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-intentions uint u0)
(define-data-var total-skips uint u0)
(define-data-var total-completions uint u0)

;; Data Maps

;; Track daily intentions
(define-map daily-intentions
  { user: principal, date: uint }
  {
    intended-supplements: uint,
    actual-supplements: uint,
    is-completed: bool,
    morning-promised: bool,
    evening-promised: bool,
    timestamp: uint
  }
)

;; Track user statistics
(define-map user-stats
  { user: principal }
  {
    total-intentions: uint,
    total-skips: uint,
    total-completions: uint,
    current-streak: uint,
    longest-streak: uint,
    last-activity: uint,
    registration-date: uint
  }
)

;; Track skip patterns
(define-map skip-reasons
  { user: principal, skip-id: uint }
  {
    date: uint,
    reason: (string-ascii 100),
    postponed-to-evening: bool,
    evening-completed: bool
  }
)

(define-map user-skip-count
  { user: principal }
  { count: uint }
)

;; Track weekly compliance
(define-map weekly-summary
  { user: principal, week: uint }
  {
    total-days: uint,
    completed-days: uint,
    skip-rate: uint
  }
)

;; Private Functions

(define-private (calculate-skip-rate (skips uint) (total uint))
  (if (> total u0)
    (/ (* skips u100) total)
    u0
  )
)

(define-private (update-streak (user principal) (completed bool))
  (let
    (
      (stats (default-to 
        { total-intentions: u0, total-skips: u0, total-completions: u0, 
          current-streak: u0, longest-streak: u0, last-activity: u0, registration-date: u0 }
        (map-get? user-stats { user: user })))
      (current-streak (get current-streak stats))
      (longest-streak (get longest-streak stats))
    )
    (if completed
      (let ((new-streak (+ current-streak u1)))
        (map-set user-stats
          { user: user }
          (merge stats {
            current-streak: new-streak,
            longest-streak: (if (> new-streak longest-streak) new-streak longest-streak),
            last-activity: stacks-block-height
          })
        )
      )
      (map-set user-stats
        { user: user }
        (merge stats {
          current-streak: u0,
          last-activity: stacks-block-height
        })
      )
    )
  )
)

;; Public Functions

;; Record morning intention to take supplements
(define-public (record-morning-intention 
  (date uint)
  (intended-supplements uint))
  (begin
    (asserts! (> intended-supplements u0) err-invalid-input)
    (asserts! (is-none (map-get? daily-intentions { user: tx-sender, date: date })) err-already-recorded)
    
    (map-set daily-intentions
      { user: tx-sender, date: date }
      {
        intended-supplements: intended-supplements,
        actual-supplements: u0,
        is-completed: false,
        morning-promised: true,
        evening-promised: false,
        timestamp: stacks-block-height
      }
    )
    
    ;; Initialize or update user stats
    (match (map-get? user-stats { user: tx-sender })
      stats
        (map-set user-stats
          { user: tx-sender }
          (merge stats {
            total-intentions: (+ (get total-intentions stats) u1),
            last-activity: stacks-block-height
          })
        )
      (begin
        (map-set user-stats
          { user: tx-sender }
          {
            total-intentions: u1,
            total-skips: u0,
            total-completions: u0,
            current-streak: u0,
            longest-streak: u0,
            last-activity: stacks-block-height,
            registration-date: stacks-block-height
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
      )
    )
    
    (var-set total-intentions (+ (var-get total-intentions) u1))
    (ok true)
  )
)

;; Record actual supplement consumption
(define-public (record-completion 
  (date uint)
  (actual-supplements uint))
  (let
    (
      (intention (unwrap! (map-get? daily-intentions { user: tx-sender, date: date }) err-not-found))
      (stats (unwrap! (map-get? user-stats { user: tx-sender }) err-not-found))
    )
    (asserts! (not (get is-completed intention)) err-already-recorded)
    
    (map-set daily-intentions
      { user: tx-sender, date: date }
      (merge intention {
        actual-supplements: actual-supplements,
        is-completed: true,
        timestamp: stacks-block-height
      })
    )
    
    (map-set user-stats
      { user: tx-sender }
      (merge stats {
        total-completions: (+ (get total-completions stats) u1),
        last-activity: stacks-block-height
      })
    )
    
    (update-streak tx-sender true)
    (var-set total-completions (+ (var-get total-completions) u1))
    (ok true)
  )
)

;; Record skip with postponement to evening
(define-public (record-skip-postpone 
  (date uint)
  (reason (string-ascii 100)))
  (let
    (
      (intention (unwrap! (map-get? daily-intentions { user: tx-sender, date: date }) err-not-found))
      (skip-count (default-to { count: u0 } (map-get? user-skip-count { user: tx-sender })))
      (new-skip-id (+ (get count skip-count) u1))
    )
    (map-set daily-intentions
      { user: tx-sender, date: date }
      (merge intention {
        evening-promised: true
      })
    )
    
    (map-set skip-reasons
      { user: tx-sender, skip-id: new-skip-id }
      {
        date: date,
        reason: reason,
        postponed-to-evening: true,
        evening-completed: false
      }
    )
    
    (map-set user-skip-count
      { user: tx-sender }
      { count: new-skip-id }
    )
    
    (ok new-skip-id)
  )
)

;; Record complete skip (morning promise converted to never)
(define-public (record-complete-skip (date uint))
  (let
    (
      (intention (unwrap! (map-get? daily-intentions { user: tx-sender, date: date }) err-not-found))
      (stats (unwrap! (map-get? user-stats { user: tx-sender }) err-not-found))
    )
    (asserts! (not (get is-completed intention)) err-already-recorded)
    
    (map-set user-stats
      { user: tx-sender }
      (merge stats {
        total-skips: (+ (get total-skips stats) u1),
        last-activity: stacks-block-height
      })
    )
    
    (update-streak tx-sender false)
    (var-set total-skips (+ (var-get total-skips) u1))
    (ok true)
  )
)

;; Read-only Functions

;; Get daily intention details
(define-read-only (get-daily-intention (user principal) (date uint))
  (map-get? daily-intentions { user: user, date: date })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Calculate personal skip rate
(define-read-only (get-skip-rate (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (ok (calculate-skip-rate 
        (get total-skips stats)
        (get total-intentions stats)
      ))
    err-not-found
  )
)

;; Get skip reason details
(define-read-only (get-skip-reason (user principal) (skip-id uint))
  (map-get? skip-reasons { user: user, skip-id: skip-id })
)

;; Get current streak
(define-read-only (get-current-streak (user principal))
  (match (map-get? user-stats { user: user })
    stats (ok (get current-streak stats))
    err-not-found
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  {
    total-users: (var-get total-users),
    total-intentions: (var-get total-intentions),
    total-skips: (var-get total-skips),
    total-completions: (var-get total-completions),
    global-skip-rate: (calculate-skip-rate (var-get total-skips) (var-get total-intentions))
  }
)

;; Calculate compliance percentage
(define-read-only (get-compliance-percentage (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (let
        (
          (total (get total-intentions stats))
          (completions (get total-completions stats))
        )
        (ok (if (> total u0)
          (/ (* completions u100) total)
          u0
        ))
      )
    err-not-found
  )
)

;; Get weekly summary
(define-read-only (get-weekly-summary (user principal) (week uint))
  (map-get? weekly-summary { user: user, week: week })
)


