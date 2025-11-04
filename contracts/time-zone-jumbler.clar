;; time-zone-jumbler.clar
;; Randomizes time zone offsets hourly to create dynamic scheduling challenges

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-initialized (err u101))
(define-constant err-already-initialized (err u102))
(define-constant err-invalid-range (err u103))
(define-constant err-invalid-offset (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-not-found (err u106))

;; Maximum offset values (in minutes)
(define-constant min-offset-value -720) ;; -12 hours
(define-constant max-offset-value 840)  ;; +14 hours

;; Data Variables
(define-data-var initialized bool false)
(define-data-var current-offset int 0)
(define-data-var offset-min int -360) ;; -6 hours default
(define-data-var offset-max int 360)  ;; +6 hours default
(define-data-var last-randomization-block uint u0)
(define-data-var randomization-interval uint u144) ;; ~1 hour in blocks
(define-data-var total-randomizations uint u0)

;; Data Maps
(define-map offset-history
  { block-height: uint }
  { offset: int, timestamp: uint }
)

(define-map authorized-admins
  { admin: principal }
  { authorized: bool }
)

(define-map timezone-metadata
  { offset: int }
  { name: (string-ascii 50), usage-count: uint }
)

;; Private Functions
(define-private (generate-random-offset (seed uint))
  (let (
    (range (+ (- (var-get offset-max) (var-get offset-min)) 1))
    (current-offset-abs (if (< (var-get current-offset) 0)
                          (to-uint (* -1 (var-get current-offset)))
                          (to-uint (var-get current-offset))))
    (random-value (mod (+ seed stacks-block-height current-offset-abs) (to-uint range)))
    (new-offset (+ (var-get offset-min) (to-int random-value)))
  )
    new-offset
  )
)

(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-admin)
  (or 
    (is-owner)
    (default-to false (get authorized (map-get? authorized-admins { admin: tx-sender })))
  )
)

(define-private (validate-offset-range (min-val int) (max-val int))
  (and
    (>= min-val min-offset-value)
    (<= max-val max-offset-value)
    (< min-val max-val)
  )
)

(define-private (record-offset-history (offset int))
  (begin
    (map-set offset-history
      { block-height: stacks-block-height }
      { offset: offset, timestamp: stacks-block-height }
    )
    (increment-timezone-usage offset)
  )
)

(define-private (increment-timezone-usage (offset int))
  (match (map-get? timezone-metadata { offset: offset })
    metadata (map-set timezone-metadata
      { offset: offset }
      { name: (get name metadata), usage-count: (+ (get usage-count metadata) u1) }
    )
    (map-set timezone-metadata
      { offset: offset }
      { name: "", usage-count: u1 }
    )
  )
)

;; Public Functions
(define-public (initialize-jumbler (min-offset int) (max-offset int))
  (begin
    (asserts! (not (var-get initialized)) err-already-initialized)
    (asserts! (is-owner) err-owner-only)
    (asserts! (validate-offset-range min-offset max-offset) err-invalid-range)
    
    (var-set offset-min min-offset)
    (var-set offset-max max-offset)
    (var-set initialized true)
    (var-set current-offset 0)
    (var-set last-randomization-block stacks-block-height)
    
    (record-offset-history 0)
    (ok true)
  )
)

(define-public (randomize-offset)
  (begin
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-admin) err-unauthorized)
    
    (let (
      (seed (+ (var-get total-randomizations) stacks-block-height))
      (new-offset (generate-random-offset seed))
    )
      (var-set current-offset new-offset)
      (var-set last-randomization-block stacks-block-height)
      (var-set total-randomizations (+ (var-get total-randomizations) u1))
      
      (record-offset-history new-offset)
      (ok new-offset)
    )
  )
)

(define-public (auto-randomize-if-needed)
  (begin
    (asserts! (var-get initialized) err-not-initialized)
    
    (let (
      (blocks-since-last (- stacks-block-height (var-get last-randomization-block)))
    )
      (if (>= blocks-since-last (var-get randomization-interval))
        (randomize-offset)
        (ok (var-get current-offset))
      )
    )
  )
)

(define-public (update-range (new-min int) (new-max int))
  (begin
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-owner) err-owner-only)
    (asserts! (validate-offset-range new-min new-max) err-invalid-range)
    
    (var-set offset-min new-min)
    (var-set offset-max new-max)
    
    ;; Adjust current offset if it's outside new range
    (if (< (var-get current-offset) new-min)
      (var-set current-offset new-min)
      (if (> (var-get current-offset) new-max)
        (var-set current-offset new-max)
        true
      )
    )
    
    (ok true)
  )
)

(define-public (set-randomization-interval (new-interval uint))
  (begin
    (asserts! (var-get initialized) err-not-initialized)
    (asserts! (is-owner) err-owner-only)
    (asserts! (> new-interval u0) err-invalid-range)
    
    (var-set randomization-interval new-interval)
    (ok true)
  )
)

(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    
    (map-set authorized-admins
      { admin: new-admin }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    
    (map-set authorized-admins
      { admin: admin }
      { authorized: false }
    )
    (ok true)
  )
)

(define-public (set-timezone-name (offset int) (name (string-ascii 50)))
  (begin
    (asserts! (is-admin) err-unauthorized)
    
    (match (map-get? timezone-metadata { offset: offset })
      metadata (map-set timezone-metadata
        { offset: offset }
        { name: name, usage-count: (get usage-count metadata) }
      )
      (map-set timezone-metadata
        { offset: offset }
        { name: name, usage-count: u0 }
      )
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-current-offset)
  (ok (var-get current-offset))
)

(define-read-only (get-configuration)
  (ok {
    initialized: (var-get initialized),
    current-offset: (var-get current-offset),
    offset-min: (var-get offset-min),
    offset-max: (var-get offset-max),
    last-randomization-block: (var-get last-randomization-block),
    randomization-interval: (var-get randomization-interval),
    total-randomizations: (var-get total-randomizations)
  })
)

(define-read-only (get-offset-history (block uint))
  (ok (map-get? offset-history { block-height: block }))
)

(define-read-only (get-timezone-metadata (offset int))
  (ok (map-get? timezone-metadata { offset: offset }))
)

(define-read-only (is-randomization-needed)
  (let (
    (blocks-since-last (- stacks-block-height (var-get last-randomization-block)))
  )
    (ok (>= blocks-since-last (var-get randomization-interval)))
  )
)

(define-read-only (is-admin-check (address principal))
  (ok (or
    (is-eq address contract-owner)
    (default-to false (get authorized (map-get? authorized-admins { admin: address })))
  ))
)

;; title: time-zone-jumbler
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

