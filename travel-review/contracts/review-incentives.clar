;; Travel Review Incentives Smart Contract
;; Enables travelers to submit reviews and earn rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-reviewed (err u102))
(define-constant err-invalid-rating (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-invalid-length (err u107))
(define-constant err-venue-exists (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-invalid-id (err u110))

;; Data Variables
(define-data-var review-counter uint u0)
(define-data-var venue-counter uint u0)
(define-data-var reward-per-review uint u1000000)
(define-data-var min-review-length uint u20)
(define-data-var contract-balance uint u0)

;; Data Maps
(define-map venues
  { venue-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    owner: principal,
    total-reviews: uint,
    avg-rating: uint,
    active: bool
  }
)

(define-map reviews
  { review-id: uint }
  {
    venue-id: uint,
    reviewer: principal,
    rating: uint,
    content: (string-utf8 500),
    timestamp: uint,
    verified: bool,
    reward-claimed: bool
  }
)

(define-map user-venue-reviews
  { user: principal, venue-id: uint }
  { review-id: uint }
)

(define-map user-stats
  { user: principal }
  {
    total-reviews: uint,
    total-rewards: uint,
    verified-reviews: uint
  }
)

;; Private Functions
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (calculate-new-avg (old-avg uint) (old-count uint) (new-rating uint))
  (if (is-eq old-count u0)
    new-rating
    (/ (+ (* old-avg old-count) new-rating) (+ old-count u1))
  )
)

;; Public Functions - Venue Management
(define-public (register-venue (name (string-ascii 100)) (location (string-ascii 100)))
  (let
    (
      (venue-id (+ (var-get venue-counter) u1))
    )
    (asserts! (> (len name) u0) err-invalid-length)
    (asserts! (> (len location) u0) err-invalid-length)
    (map-set venues
      { venue-id: venue-id }
      {
        name: name,
        location: location,
        owner: tx-sender,
        total-reviews: u0,
        avg-rating: u0,
        active: true
      }
    )
    (var-set venue-counter venue-id)
    (ok venue-id)
  )
)

(define-public (toggle-venue-status (venue-id uint))
  (let
    (
      (venue (unwrap! (map-get? venues { venue-id: venue-id }) err-not-found))
      (validated-id venue-id)
    )
    (asserts! (> validated-id u0) err-invalid-id)
    (asserts! (<= validated-id (var-get venue-counter)) err-invalid-id)
    (asserts! (is-eq (get owner venue) tx-sender) err-owner-only)
    (map-set venues
      { venue-id: validated-id }
      (merge venue { active: (not (get active venue)) })
    )
    (ok true)
  )
)

;; Public Functions - Review Management
(define-public (submit-review (venue-id uint) (rating uint) (content (string-utf8 500)))
  (let
    (
      (review-id (+ (var-get review-counter) u1))
      (validated-venue-id venue-id)
      (validated-rating rating)
      (venue (unwrap! (map-get? venues { venue-id: validated-venue-id }) err-not-found))
      (user-review (map-get? user-venue-reviews { user: tx-sender, venue-id: validated-venue-id }))
      (user-data (default-to { total-reviews: u0, total-rewards: u0, verified-reviews: u0 }
                   (map-get? user-stats { user: tx-sender })))
    )
    (asserts! (> validated-venue-id u0) err-invalid-id)
    (asserts! (<= validated-venue-id (var-get venue-counter)) err-invalid-id)
    (asserts! (and (>= validated-rating u1) (<= validated-rating u5)) err-invalid-rating)
    (asserts! (>= (len content) (var-get min-review-length)) err-invalid-length)
    (asserts! (get active venue) err-not-found)
    (asserts! (is-none user-review) err-already-reviewed)
    
    (map-set reviews
      { review-id: review-id }
      {
        venue-id: validated-venue-id,
        reviewer: tx-sender,
        rating: validated-rating,
        content: content,
        timestamp: block-height,
        verified: false,
        reward-claimed: false
      }
    )
    
    (map-set user-venue-reviews
      { user: tx-sender, venue-id: validated-venue-id }
      { review-id: review-id }
    )
    
    (let
      (
        (new-avg (calculate-new-avg (get avg-rating venue) (get total-reviews venue) validated-rating))
      )
      (map-set venues
        { venue-id: validated-venue-id }
        (merge venue {
          total-reviews: (+ (get total-reviews venue) u1),
          avg-rating: new-avg
        })
      )
    )
    
    (map-set user-stats
      { user: tx-sender }
      (merge user-data { total-reviews: (+ (get total-reviews user-data) u1) })
    )
    
    (var-set review-counter review-id)
    (ok review-id)
  )
)

(define-public (verify-review (review-id uint))
  (let
    (
      (validated-id review-id)
      (review (unwrap! (map-get? reviews { review-id: validated-id }) err-not-found))
      (venue (unwrap! (map-get? venues { venue-id: (get venue-id review) }) err-not-found))
      (user-data (unwrap! (map-get? user-stats { user: (get reviewer review) }) err-not-found))
    )
    (asserts! (> validated-id u0) err-invalid-id)
    (asserts! (<= validated-id (var-get review-counter)) err-invalid-id)
    (asserts! (is-eq (get owner venue) tx-sender) err-owner-only)
    (asserts! (not (get verified review)) err-already-verified)
    
    (map-set reviews
      { review-id: validated-id }
      (merge review { verified: true })
    )
    
    (map-set user-stats
      { user: (get reviewer review) }
      (merge user-data { verified-reviews: (+ (get verified-reviews user-data) u1) })
    )
    
    (ok true)
  )
)

(define-public (claim-reward (review-id uint))
  (let
    (
      (validated-id review-id)
      (review (unwrap! (map-get? reviews { review-id: validated-id }) err-not-found))
      (user-data (unwrap! (map-get? user-stats { user: tx-sender }) err-not-found))
      (reward-amount (var-get reward-per-review))
    )
    (asserts! (> validated-id u0) err-invalid-id)
    (asserts! (<= validated-id (var-get review-counter)) err-invalid-id)
    (asserts! (is-eq (get reviewer review) tx-sender) err-owner-only)
    (asserts! (get verified review) err-not-verified)
    (asserts! (not (get reward-claimed review)) err-already-verified)
    (asserts! (>= (var-get contract-balance) reward-amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? reward-amount tx-sender (get reviewer review))))
    
    (map-set reviews
      { review-id: validated-id }
      (merge review { reward-claimed: true })
    )
    
    (map-set user-stats
      { user: tx-sender }
      (merge user-data { total-rewards: (+ (get total-rewards user-data) reward-amount) })
    )
    
    (var-set contract-balance (- (var-get contract-balance) reward-amount))
    (ok reward-amount)
  )
)

;; Admin Functions
(define-public (fund-contract (amount uint))
  (let
    (
      (validated-amount amount)
      (new-balance (+ (var-get contract-balance) validated-amount))
    )
    (asserts! (> validated-amount u0) err-invalid-amount)
    (asserts! (>= new-balance (var-get contract-balance)) err-invalid-amount)
    (try! (stx-transfer? validated-amount tx-sender (as-contract tx-sender)))
    (var-set contract-balance new-balance)
    (ok true)
  )
)

(define-public (set-reward-amount (amount uint))
  (let
    (
      (validated-amount amount)
    )
    (asserts! (is-owner) err-owner-only)
    (asserts! (> validated-amount u0) err-invalid-amount)
    (var-set reward-per-review validated-amount)
    (ok true)
  )
)

(define-public (set-min-review-length (length uint))
  (let
    (
      (validated-length length)
    )
    (asserts! (is-owner) err-owner-only)
    (asserts! (> validated-length u0) err-invalid-amount)
    (asserts! (<= validated-length u500) err-invalid-amount)
    (var-set min-review-length validated-length)
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-venue (venue-id uint))
  (map-get? venues { venue-id: venue-id })
)

(define-read-only (get-review (review-id uint))
  (map-get? reviews { review-id: review-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-user-venue-review (user principal) (venue-id uint))
  (map-get? user-venue-reviews { user: user, venue-id: venue-id })
)

(define-read-only (get-contract-balance)
  (ok (var-get contract-balance))
)

(define-read-only (get-reward-amount)
  (ok (var-get reward-per-review))
)

(define-read-only (get-counters)
  (ok {
    total-venues: (var-get venue-counter),
    total-reviews: (var-get review-counter)
  })
)