;; Childcare Scheduling and Coordination
;; Coordinates childcare exchanges, scheduling, and activity planning

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-status (err u204))
(define-constant err-invalid-time (err u205))
(define-constant err-conflict (err u206))

;; Data Variables
(define-data-var schedule-id-nonce uint u0)
(define-data-var activity-id-nonce uint u0)
(define-data-var time-credit-id-nonce uint u0)
(define-data-var backup-id-nonce uint u0)

;; Data Maps
(define-map schedules
  { schedule-id: uint }
  {
    family-provider-id: uint,
    family-receiver-id: uint,
    schedule-date: uint,
    start-time: uint,
    end-time: uint,
    num-children: uint,
    status: (string-ascii 20),
    location: (string-ascii 200),
    notes: (string-ascii 500),
    created-block: uint,
    confirmed: bool
  }
)

(define-map activities
  { activity-id: uint }
  {
    schedule-id: uint,
    activity-name: (string-ascii 100),
    activity-type: (string-ascii 50),
    description: (string-ascii 500),
    duration: uint,
    educational: bool,
    materials-needed: (string-ascii 300),
    age-appropriate-min: uint,
    age-appropriate-max: uint
  }
)

(define-map time-credits
  { family-id: uint }
  {
    total-hours-provided: uint,
    total-hours-received: uint,
    balance: int,
    last-updated: uint
  }
)

(define-map time-transactions
  { transaction-id: uint }
  {
    schedule-id: uint,
    provider-id: uint,
    receiver-id: uint,
    hours: uint,
    transaction-date: uint,
    verified: bool
  }
)

(define-map backup-arrangements
  { backup-id: uint }
  {
    primary-schedule-id: uint,
    backup-family-id: uint,
    priority: uint,
    confirmed: bool,
    notes: (string-ascii 300)
  }
)

(define-map child-attendance
  { schedule-id: uint, child-index: uint }
  {
    family-id: uint,
    child-name: (string-ascii 100),
    checked-in: bool,
    check-in-time: uint,
    checked-out: bool,
    check-out-time: uint,
    notes: (string-ascii 300)
  }
)

(define-map special-events
  { event-id: uint }
  {
    event-name: (string-ascii 100),
    event-date: uint,
    organizer-family-id: uint,
    location: (string-ascii 200),
    max-children: uint,
    registered-count: uint,
    description: (string-ascii 500),
    status: (string-ascii 20)
  }
)

(define-map routine-schedules
  { family-id: uint, day-of-week: uint }
  {
    recurring: bool,
    start-time: uint,
    end-time: uint,
    available-slots: uint,
    notes: (string-ascii 300)
  }
)

;; Read-only functions
(define-read-only (get-schedule (schedule-id uint))
  (map-get? schedules { schedule-id: schedule-id })
)

(define-read-only (get-activity (activity-id uint))
  (map-get? activities { activity-id: activity-id })
)

(define-read-only (get-time-credits (family-id uint))
  (map-get? time-credits { family-id: family-id })
)

(define-read-only (get-time-transaction (transaction-id uint))
  (map-get? time-transactions { transaction-id: transaction-id })
)

(define-read-only (get-backup-arrangement (backup-id uint))
  (map-get? backup-arrangements { backup-id: backup-id })
)

(define-read-only (get-child-attendance (schedule-id uint) (child-index uint))
  (map-get? child-attendance { schedule-id: schedule-id, child-index: child-index })
)

(define-read-only (get-special-event (event-id uint))
  (map-get? special-events { event-id: event-id })
)

(define-read-only (get-routine-schedule (family-id uint) (day-of-week uint))
  (map-get? routine-schedules { family-id: family-id, day-of-week: day-of-week })
)

(define-read-only (get-schedule-id-nonce)
  (ok (var-get schedule-id-nonce))
)

(define-read-only (calculate-balance (family-id uint))
  (match (map-get? time-credits { family-id: family-id })
    credits (ok (get balance credits))
    (ok 0)
  )
)

;; Public functions
(define-public (create-schedule
    (family-provider-id uint)
    (family-receiver-id uint)
    (schedule-date uint)
    (start-time uint)
    (end-time uint)
    (num-children uint)
    (location (string-ascii 200))
    (notes (string-ascii 500))
  )
  (let
    (
      (new-schedule-id (+ (var-get schedule-id-nonce) u1))
    )
    (asserts! (< start-time end-time) err-invalid-time)
    (map-set schedules
      { schedule-id: new-schedule-id }
      {
        family-provider-id: family-provider-id,
        family-receiver-id: family-receiver-id,
        schedule-date: schedule-date,
        start-time: start-time,
        end-time: end-time,
        num-children: num-children,
        status: "pending",
        location: location,
        notes: notes,
        created-block: stacks-block-height,
        confirmed: false
      }
    )
    (var-set schedule-id-nonce new-schedule-id)
    (ok new-schedule-id)
  )
)

(define-public (confirm-schedule (schedule-id uint))
  (let
    (
      (schedule-data (unwrap! (map-get? schedules { schedule-id: schedule-id }) err-not-found))
    )
    (map-set schedules
      { schedule-id: schedule-id }
      (merge schedule-data { confirmed: true, status: "confirmed" })
    )
    (ok true)
  )
)

(define-public (add-activity
    (schedule-id uint)
    (activity-name (string-ascii 100))
    (activity-type (string-ascii 50))
    (description (string-ascii 500))
    (duration uint)
    (educational bool)
    (materials-needed (string-ascii 300))
    (age-appropriate-min uint)
    (age-appropriate-max uint)
  )
  (let
    (
      (new-activity-id (+ (var-get activity-id-nonce) u1))
    )
    (asserts! (is-some (map-get? schedules { schedule-id: schedule-id })) err-not-found)
    (map-set activities
      { activity-id: new-activity-id }
      {
        schedule-id: schedule-id,
        activity-name: activity-name,
        activity-type: activity-type,
        description: description,
        duration: duration,
        educational: educational,
        materials-needed: materials-needed,
        age-appropriate-min: age-appropriate-min,
        age-appropriate-max: age-appropriate-max
      }
    )
    (var-set activity-id-nonce new-activity-id)
    (ok new-activity-id)
  )
)

(define-public (initialize-time-credits (family-id uint))
  (begin
    (asserts! (is-none (map-get? time-credits { family-id: family-id })) err-already-exists)
    (map-set time-credits
      { family-id: family-id }
      {
        total-hours-provided: u0,
        total-hours-received: u0,
        balance: 0,
        last-updated: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (record-time-transaction
    (schedule-id uint)
    (provider-id uint)
    (receiver-id uint)
    (hours uint)
  )
  (let
    (
      (new-transaction-id (+ (var-get time-credit-id-nonce) u1))
      (provider-credits (default-to 
        { total-hours-provided: u0, total-hours-received: u0, balance: 0, last-updated: stacks-block-height }
        (map-get? time-credits { family-id: provider-id })
      ))
      (receiver-credits (default-to 
        { total-hours-provided: u0, total-hours-received: u0, balance: 0, last-updated: stacks-block-height }
        (map-get? time-credits { family-id: receiver-id })
      ))
    )
    (map-set time-transactions
      { transaction-id: new-transaction-id }
      {
        schedule-id: schedule-id,
        provider-id: provider-id,
        receiver-id: receiver-id,
        hours: hours,
        transaction-date: stacks-block-height,
        verified: true
      }
    )
    (map-set time-credits
      { family-id: provider-id }
      (merge provider-credits {
        total-hours-provided: (+ (get total-hours-provided provider-credits) hours),
        balance: (+ (get balance provider-credits) (to-int hours)),
        last-updated: stacks-block-height
      })
    )
    (map-set time-credits
      { family-id: receiver-id }
      (merge receiver-credits {
        total-hours-received: (+ (get total-hours-received receiver-credits) hours),
        balance: (- (get balance receiver-credits) (to-int hours)),
        last-updated: stacks-block-height
      })
    )
    (var-set time-credit-id-nonce new-transaction-id)
    (ok new-transaction-id)
  )
)

(define-public (add-backup-arrangement
    (primary-schedule-id uint)
    (backup-family-id uint)
    (priority uint)
    (notes (string-ascii 300))
  )
  (let
    (
      (new-backup-id (+ (var-get backup-id-nonce) u1))
    )
    (asserts! (is-some (map-get? schedules { schedule-id: primary-schedule-id })) err-not-found)
    (map-set backup-arrangements
      { backup-id: new-backup-id }
      {
        primary-schedule-id: primary-schedule-id,
        backup-family-id: backup-family-id,
        priority: priority,
        confirmed: false,
        notes: notes
      }
    )
    (var-set backup-id-nonce new-backup-id)
    (ok new-backup-id)
  )
)

(define-public (confirm-backup-arrangement (backup-id uint))
  (let
    (
      (backup-data (unwrap! (map-get? backup-arrangements { backup-id: backup-id }) err-not-found))
    )
    (map-set backup-arrangements
      { backup-id: backup-id }
      (merge backup-data { confirmed: true })
    )
    (ok true)
  )
)

(define-public (check-in-child
    (schedule-id uint)
    (child-index uint)
    (family-id uint)
    (child-name (string-ascii 100))
  )
  (begin
    (asserts! (is-some (map-get? schedules { schedule-id: schedule-id })) err-not-found)
    (map-set child-attendance
      { schedule-id: schedule-id, child-index: child-index }
      {
        family-id: family-id,
        child-name: child-name,
        checked-in: true,
        check-in-time: stacks-block-height,
        checked-out: false,
        check-out-time: u0,
        notes: ""
      }
    )
    (ok true)
  )
)

(define-public (check-out-child (schedule-id uint) (child-index uint) (notes (string-ascii 300)))
  (let
    (
      (attendance-data (unwrap! (map-get? child-attendance { schedule-id: schedule-id, child-index: child-index }) err-not-found))
    )
    (map-set child-attendance
      { schedule-id: schedule-id, child-index: child-index }
      (merge attendance-data { checked-out: true, check-out-time: stacks-block-height, notes: notes })
    )
    (ok true)
  )
)

(define-public (create-special-event
    (event-name (string-ascii 100))
    (event-date uint)
    (organizer-family-id uint)
    (location (string-ascii 200))
    (max-children uint)
    (description (string-ascii 500))
  )
  (let
    (
      (new-event-id (+ (var-get schedule-id-nonce) u1))
    )
    (map-set special-events
      { event-id: new-event-id }
      {
        event-name: event-name,
        event-date: event-date,
        organizer-family-id: organizer-family-id,
        location: location,
        max-children: max-children,
        registered-count: u0,
        description: description,
        status: "open"
      }
    )
    (ok new-event-id)
  )
)

(define-public (set-routine-schedule
    (family-id uint)
    (day-of-week uint)
    (recurring bool)
    (start-time uint)
    (end-time uint)
    (available-slots uint)
    (notes (string-ascii 300))
  )
  (begin
    (asserts! (< start-time end-time) err-invalid-time)
    (asserts! (<= day-of-week u7) err-invalid-status)
    (map-set routine-schedules
      { family-id: family-id, day-of-week: day-of-week }
      {
        recurring: recurring,
        start-time: start-time,
        end-time: end-time,
        available-slots: available-slots,
        notes: notes
      }
    )
    (ok true)
  )
)

(define-public (cancel-schedule (schedule-id uint))
  (let
    (
      (schedule-data (unwrap! (map-get? schedules { schedule-id: schedule-id }) err-not-found))
    )
    (map-set schedules
      { schedule-id: schedule-id }
      (merge schedule-data { status: "cancelled" })
    )
    (ok true)
  )
)

(define-public (complete-schedule (schedule-id uint))
  (let
    (
      (schedule-data (unwrap! (map-get? schedules { schedule-id: schedule-id }) err-not-found))
    )
    (asserts! (get confirmed schedule-data) err-invalid-status)
    (map-set schedules
      { schedule-id: schedule-id }
      (merge schedule-data { status: "completed" })
    )
    (ok true)
  )
)

;; title: childcare-scheduling-and-coordination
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

