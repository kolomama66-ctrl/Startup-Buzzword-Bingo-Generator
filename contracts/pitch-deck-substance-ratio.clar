;; title: pitch-deck-substance-ratio
;; version: 1.0.0
;; summary: Analyzes pitch decks to calculate substance-to-style ratio
;; description: This contract tracks pitch deck metrics including total slides,
;;              gradient usage, and substance indicators to determine if a pitch
;;              is all style or has real content.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-input (err u101))
(define-constant err-deck-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-zero-division (err u104))
(define-constant err-unauthorized (err u105))

;; Minimum substance threshold (percentage)
(define-constant min-substance-threshold u10)

;; Maximum allowed gradient count before penalty
(define-constant max-gradient-threshold u20)

;; Data Variables
(define-data-var total-submissions uint u0)
(define-data-var highest-substance-score uint u0)
(define-data-var lowest-substance-score uint u100)

;; Data Maps

;; Main pitch deck storage
(define-map pitch-decks
  { owner: principal }
  {
    total-slides: uint,
    gradient-count: uint,
    substance-slides: uint,
    substance-ratio: uint,
    style-score: uint,
    timestamp: uint,
    is-approved: bool
  }
)

;; Submission history tracking
(define-map submission-history
  { submission-id: uint }
  {
    owner: principal,
    total-slides: uint,
    gradient-count: uint,
    substance-slides: uint,
    substance-ratio: uint,
    timestamp: uint
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-submissions: uint,
    best-ratio: uint,
    worst-ratio: uint,
    avg-gradient-usage: uint
  }
)

;; Leaderboard tracking (top substance ratios)
(define-map leaderboard
  { rank: uint }
  {
    owner: principal,
    substance-ratio: uint,
    total-slides: uint
  }
)

;; Public Functions

;; Submit a pitch deck for analysis
(define-public (submit-pitch-deck (total-slides uint) (gradient-count uint) (substance-slides uint))
  (let
    (
      (sender tx-sender)
      (submission-id (var-get total-submissions))
      (calculated-ratio (calculate-substance-ratio total-slides substance-slides))
      (style-score (calculate-style-score total-slides gradient-count))
    )
    ;; Validate inputs
    (asserts! (> total-slides u0) err-invalid-input)
    (asserts! (<= gradient-count total-slides) err-invalid-input)
    (asserts! (<= substance-slides total-slides) err-invalid-input)
    
    ;; Check if deck already exists for this user
    (asserts! (is-none (map-get? pitch-decks { owner: sender })) err-already-exists)
    
    ;; Store pitch deck data
    (map-set pitch-decks
      { owner: sender }
      {
        total-slides: total-slides,
        gradient-count: gradient-count,
        substance-slides: substance-slides,
        substance-ratio: calculated-ratio,
        style-score: style-score,
        timestamp: stacks-block-height,
        is-approved: (>= calculated-ratio min-substance-threshold)
      }
    )
    
    ;; Store submission history
    (map-set submission-history
      { submission-id: submission-id }
      {
        owner: sender,
        total-slides: total-slides,
        gradient-count: gradient-count,
        substance-slides: substance-slides,
        substance-ratio: calculated-ratio,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update user statistics
    (update-user-stats sender calculated-ratio gradient-count)
    
    ;; Update global statistics
    (var-set total-submissions (+ submission-id u1))
    (update-global-scores calculated-ratio)
    
    ;; Update leaderboard if ratio is high enough
    (update-leaderboard sender calculated-ratio total-slides)
    
    (ok calculated-ratio)
  )
)

;; Update existing pitch deck
(define-public (update-pitch-deck (total-slides uint) (gradient-count uint) (substance-slides uint))
  (let
    (
      (sender tx-sender)
      (calculated-ratio (calculate-substance-ratio total-slides substance-slides))
      (style-score (calculate-style-score total-slides gradient-count))
    )
    ;; Validate inputs
    (asserts! (> total-slides u0) err-invalid-input)
    (asserts! (<= gradient-count total-slides) err-invalid-input)
    (asserts! (<= substance-slides total-slides) err-invalid-input)
    
    ;; Check if deck exists
    (asserts! (is-some (map-get? pitch-decks { owner: sender })) err-deck-not-found)
    
    ;; Update pitch deck data
    (map-set pitch-decks
      { owner: sender }
      {
        total-slides: total-slides,
        gradient-count: gradient-count,
        substance-slides: substance-slides,
        substance-ratio: calculated-ratio,
        style-score: style-score,
        timestamp: stacks-block-height,
        is-approved: (>= calculated-ratio min-substance-threshold)
      }
    )
    
    (ok calculated-ratio)
  )
)

;; Delete pitch deck
(define-public (delete-pitch-deck)
  (let
    (
      (sender tx-sender)
    )
    ;; Check if deck exists
    (asserts! (is-some (map-get? pitch-decks { owner: sender })) err-deck-not-found)
    
    ;; Delete the deck
    (map-delete pitch-decks { owner: sender })
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get pitch deck details
(define-read-only (get-pitch-deck (owner principal))
  (map-get? pitch-decks { owner: owner })
)

;; Get substance ratio for a user
(define-read-only (get-substance-ratio (owner principal))
  (match (map-get? pitch-decks { owner: owner })
    deck (some (get substance-ratio deck))
    none
  )
)

;; Get style score for a user
(define-read-only (get-style-score (owner principal))
  (match (map-get? pitch-decks { owner: owner })
    deck (some (get style-score deck))
    none
  )
)

;; Check if pitch deck is approved
(define-read-only (is-deck-approved (owner principal))
  (match (map-get? pitch-decks { owner: owner })
    deck (ok (get is-approved deck))
    err-deck-not-found
  )
)

;; Get submission history by ID
(define-read-only (get-submission (submission-id uint))
  (map-get? submission-history { submission-id: submission-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get leaderboard entry
(define-read-only (get-leaderboard-entry (rank uint))
  (map-get? leaderboard { rank: rank })
)

;; Get total submissions count
(define-read-only (get-total-submissions)
  (ok (var-get total-submissions))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-submissions: (var-get total-submissions),
    highest-substance: (var-get highest-substance-score),
    lowest-substance: (var-get lowest-substance-score)
  })
)

;; Private Functions

;; Calculate substance ratio (percentage)
(define-private (calculate-substance-ratio (total-slides uint) (substance-slides uint))
  (if (is-eq total-slides u0)
    u0
    (/ (* substance-slides u100) total-slides)
  )
)

;; Calculate style score based on gradient usage
(define-private (calculate-style-score (total-slides uint) (gradient-count uint))
  (if (is-eq total-slides u0)
    u0
    (let
      (
        (gradient-ratio (/ (* gradient-count u100) total-slides))
      )
      (if (> gradient-ratio u50)
        u100  ;; Maximum style score
        (* gradient-ratio u2)
      )
    )
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (new-ratio uint) (gradient-count uint))
  (match (map-get? user-stats { user: user })
    current-stats
      (let
        (
          (new-total (+ (get total-submissions current-stats) u1))
          (new-best (if (> new-ratio (get best-ratio current-stats)) new-ratio (get best-ratio current-stats)))
          (new-worst (if (< new-ratio (get worst-ratio current-stats)) new-ratio (get worst-ratio current-stats)))
          (current-avg (get avg-gradient-usage current-stats))
          (new-avg (/ (+ (* current-avg (get total-submissions current-stats)) gradient-count) new-total))
        )
        (map-set user-stats
          { user: user }
          {
            total-submissions: new-total,
            best-ratio: new-best,
            worst-ratio: new-worst,
            avg-gradient-usage: new-avg
          }
        )
      )
    ;; First submission for this user
    (map-set user-stats
      { user: user }
      {
        total-submissions: u1,
        best-ratio: new-ratio,
        worst-ratio: new-ratio,
        avg-gradient-usage: gradient-count
      }
    )
  )
)

;; Update global scores
(define-private (update-global-scores (ratio uint))
  (begin
    (if (> ratio (var-get highest-substance-score))
      (var-set highest-substance-score ratio)
      false
    )
    (if (< ratio (var-get lowest-substance-score))
      (var-set lowest-substance-score ratio)
      false
    )
  )
)

;; Update leaderboard (top 10)
(define-private (update-leaderboard (user principal) (ratio uint) (total-slides uint))
  (begin
    ;; Simple implementation - update rank 1 if better than current
    (match (map-get? leaderboard { rank: u1 })
      current-leader
        (if (> ratio (get substance-ratio current-leader))
          (map-set leaderboard { rank: u1 } { owner: user, substance-ratio: ratio, total-slides: total-slides })
          false
        )
      ;; No leader yet, set this as rank 1
      (map-set leaderboard { rank: u1 } { owner: user, substance-ratio: ratio, total-slides: total-slides })
    )
  )
)

