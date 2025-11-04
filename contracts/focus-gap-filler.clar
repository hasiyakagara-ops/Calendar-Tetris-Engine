;; focus-gap-filler.clar
;; Inserts 15-min 'syncs' between 15-min 'syncs' to maximize calendar density

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-initialized (err u201))
(define-constant err-already-initialized (err u202))
(define-constant err-invalid-time (err u203))
(define-constant err-sync-exists (err u204))
(define-constant err-sync-not-found (err u205))
(define-constant err-unauthorized (err u206))
(define-constant err-calendar-full (err u207))
(define-constant err-invalid-duration (err u208))

;; Sync duration in minutes
(define-constant sync-duration u15)
(define-constant minutes-per-day u1440)
(define-constant max-syncs-per-day u96) ;; 24 hours * 4 slots per hour

;; Data Variables
(define-data-var initialized bool false)
(define-data-var total-syncs uint u0)
(define-data-var total-gaps-filled uint u0)
(define-data-var calendar-density uint u0) ;; percentage * 100
(define-data-var auto-fill-enabled bool true)
(define-data-var max-daily-syncs uint u48) ;; 12 hours default

;; Data Maps
(define-map scheduled-syncs
  { sync-id: uint }
  { 
    start-time: uint,
    end-time: uint,
    duration: uint,
    owner: principal,
    title: (string-ascii 100),
    active: bool
  }
)

(define-map user-syncs
  { user: principal, day: uint }
  { sync-ids: (list 96 uint), count: uint }
)

(define-map time-slot-occupancy
  { slot-time: uint }
  { occupied: bool, sync-id: uint }
)

(define-map authorized-schedulers
  { scheduler: principal }
  { authorized: bool }
)

(define-map gap-fill-history
  { fill-id: uint }
  { original-gap-start: uint, original-gap-end: uint, syncs-added: uint, timestamp: uint }
)

;; Private Functions
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized)
  (or 
    (is-owner)
    (default-to false (get authorized (map-get? authorized-schedulers { scheduler: tx-sender })))
  )
)

(define-private (validate-time-slot (start uint) (duration uint))
  (and
    (> duration u0)
    (<= duration u240) ;; max 4 hours
    (is-eq (mod duration sync-duration) u0) ;; must be multiple of 15 min
    (< start minutes-per-day)
  )
)

(define-private (calculate-end-time (start uint) (duration uint))
  (+ start duration)
)

(define-private (is-slot-available (slot-time uint))
  (not (default-to false (get occupied (map-get? time-slot-occupancy { slot-time: slot-time }))))
)

(define-private (mark-slot-occupied (slot-time uint) (sync-id uint))
  (map-set time-slot-occupancy
    { slot-time: slot-time }
    { occupied: true, sync-id: sync-id }
  )
)

(define-private (mark-slot-free (slot-time uint))
  (map-set time-slot-occupancy
    { slot-time: slot-time }
    { occupied: false, sync-id: u0 }
  )
)

(define-private (update-calendar-density)
  (let (
    (occupied-slots (var-get total-syncs))
    (total-slots max-syncs-per-day)
    (density (/ (* occupied-slots u10000) total-slots))
  )
    (var-set calendar-density density)
    density
  )
)

(define-private (find-next-gap (start-time uint))
  (let (
    (next-slot (+ start-time sync-duration))
  )
    (if (and (< next-slot minutes-per-day) (is-slot-available next-slot))
      (some next-slot)
      none
    )
  )
)

(define-private (increment-sync-counter)
  (begin
    (var-set total-syncs (+ (var-get total-syncs) u1))
    (var-get total-syncs)
  )
)

;; Public Functions
(define-public (initialize-filler)
  (begin
    (asserts! (not (var-get initialized)) err-already-initialized)
    (asserts! (is-owner) err-owner-only)
    
    (var-set initialized true)
    (var-set total-syncs u0)
    (var-set total-gaps-filled u0)
    (var-set calendar-density u0)
    
    (ok true)
  )
)

(define-public (schedule-sync (start-time uint) (duration uint) (title (string-ascii 100)))
  (begin
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-authorized) err-unauthorized)
    (asserts! (validate-time-slot start-time duration) err-invalid-time)
    (asserts! (is-slot-available start-time) err-sync-exists)
    
    (let (
      (sync-id (increment-sync-counter))
      (end-time (calculate-end-time start-time duration))
    )
      (map-set scheduled-syncs
        { sync-id: sync-id }
        {
          start-time: start-time,
          end-time: end-time,
          duration: duration,
          owner: tx-sender,
          title: title,
          active: true
        }
      )
      
      (mark-slot-occupied start-time sync-id)
      (update-calendar-density)
      
      (ok sync-id)
    )
  )
)

(define-public (fill-gaps (start-search uint) (max-fills uint))
  (begin
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-authorized) err-unauthorized)
    (asserts! (< start-search minutes-per-day) err-invalid-time)
    (asserts! (> max-fills u0) err-invalid-time)
    
    (let (
      (fill-id (+ (var-get total-gaps-filled) u1))
    )
      (var-set total-gaps-filled fill-id)
      (map-set gap-fill-history
        { fill-id: fill-id }
        {
          original-gap-start: start-search,
          original-gap-end: minutes-per-day,
          syncs-added: u0,
          timestamp: stacks-block-height
        }
      )
      (update-calendar-density)
      (ok fill-id)
    )
  )
)

(define-public (remove-sync (sync-id uint))
  (let (
    (sync-data (unwrap! (map-get? scheduled-syncs { sync-id: sync-id }) err-sync-not-found))
  )
    (asserts! (or (is-owner) (is-eq tx-sender (get owner sync-data))) err-unauthorized)
    (asserts! (get active sync-data) err-sync-not-found)
    
    (map-set scheduled-syncs
      { sync-id: sync-id }
      (merge sync-data { active: false })
    )
    
    (mark-slot-free (get start-time sync-data))
    (var-set total-syncs (- (var-get total-syncs) u1))
    (update-calendar-density)
    
    (ok true)
  )
)

(define-public (update-sync-duration (sync-id uint) (new-duration uint))
  (let (
    (sync-data (unwrap! (map-get? scheduled-syncs { sync-id: sync-id }) err-sync-not-found))
  )
    (asserts! (or (is-owner) (is-eq tx-sender (get owner sync-data))) err-unauthorized)
    (asserts! (get active sync-data) err-sync-not-found)
    (asserts! (is-eq (mod new-duration sync-duration) u0) err-invalid-duration)
    
    (map-set scheduled-syncs
      { sync-id: sync-id }
      (merge sync-data { 
        duration: new-duration,
        end-time: (+ (get start-time sync-data) new-duration)
      })
    )
    
    (ok true)
  )
)

(define-public (toggle-auto-fill)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set auto-fill-enabled (not (var-get auto-fill-enabled)))
    (ok (var-get auto-fill-enabled))
  )
)

(define-public (add-scheduler (new-scheduler principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    
    (map-set authorized-schedulers
      { scheduler: new-scheduler }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (remove-scheduler (scheduler principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    
    (map-set authorized-schedulers
      { scheduler: scheduler }
      { authorized: false }
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-calendar-density)
  (ok (var-get calendar-density))
)

(define-read-only (get-sync-details (sync-id uint))
  (ok (map-get? scheduled-syncs { sync-id: sync-id }))
)

(define-read-only (is-slot-occupied (slot-time uint))
  (ok (default-to false (get occupied (map-get? time-slot-occupancy { slot-time: slot-time }))))
)

(define-read-only (get-total-syncs)
  (ok (var-get total-syncs))
)

(define-read-only (get-total-gaps-filled)
  (ok (var-get total-gaps-filled))
)

(define-read-only (get-gap-fill-history (fill-id uint))
  (ok (map-get? gap-fill-history { fill-id: fill-id }))
)

(define-read-only (is-auto-fill-enabled)
  (ok (var-get auto-fill-enabled))
)

(define-read-only (get-system-stats)
  (ok {
    initialized: (var-get initialized),
    total-syncs: (var-get total-syncs),
    total-gaps-filled: (var-get total-gaps-filled),
    calendar-density: (var-get calendar-density),
    auto-fill-enabled: (var-get auto-fill-enabled),
    max-daily-syncs: (var-get max-daily-syncs)
  })
)

;; title: focus-gap-filler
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

