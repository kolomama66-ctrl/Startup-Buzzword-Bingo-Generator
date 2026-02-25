;; title: revolutionary-idea-uniqueness-checker
;; version: 1.0.0
;; summary: Validates whether startup ideas are unique or derivative
;; description: This contract maintains a registry of startup ideas and checks
;;              for "Uber for X" patterns and derivative concepts, providing
;;              uniqueness scores and similarity detection.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-input (err u201))
(define-constant err-idea-not-found (err u202))
(define-constant err-already-registered (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-description-too-short (err u205))

;; Uniqueness threshold (percentage) - below this is considered derivative
(define-constant uniqueness-threshold u30)

;; Minimum description length
(define-constant min-description-length u10)

;; Maximum ideas per user
(define-constant max-ideas-per-user u50)

;; Data Variables
(define-data-var total-ideas uint u0)
(define-data-var total-uber-for-x uint u0)
(define-data-var most-common-category (string-ascii 50) "ride-sharing")

;; Data Maps

;; Main idea registry
(define-map idea-registry
  { idea-id: uint }
  {
    owner: principal,
    description: (string-ascii 500),
    category: (string-ascii 50),
    uniqueness-score: uint,
    similarity-count: uint,
    is-uber-for-x: bool,
    timestamp: uint,
    validation-status: (string-ascii 20)
  }
)

;; User to idea mapping
(define-map user-ideas
  { user: principal, index: uint }
  { idea-id: uint }
)

;; User idea count
(define-map user-idea-count
  { user: principal }
  { count: uint }
)

;; Category statistics
(define-map category-stats
  { category: (string-ascii 50) }
  {
    total-ideas: uint,
    uber-for-x-count: uint,
    avg-uniqueness: uint
  }
)

;; Idea similarity mapping (tracks which ideas are similar)
(define-map idea-similarities
  { idea-id-1: uint, idea-id-2: uint }
  { similarity-score: uint }
)

;; Keyword tracking for pattern detection
(define-map keyword-registry
  { keyword: (string-ascii 50) }
  { occurrence-count: uint }
)

;; Public Functions

;; Register a new startup idea
(define-public (register-idea (description (string-ascii 500)) (category (string-ascii 50)))
  (let
    (
      (sender tx-sender)
      (idea-id (var-get total-ideas))
      (desc-len (len description))
      (is-derivative (check-if-uber-for-x description))
      (uniqueness (calculate-uniqueness description category))
    )
    ;; Validate inputs
    (asserts! (>= desc-len min-description-length) err-description-too-short)
    (asserts! (> (len category) u0) err-invalid-input)
    
    ;; Check user hasn't exceeded max ideas
    (asserts! (< (get-user-idea-count-internal sender) max-ideas-per-user) err-invalid-input)
    
    ;; Store the idea
    (map-set idea-registry
      { idea-id: idea-id }
      {
        owner: sender,
        description: description,
        category: category,
        uniqueness-score: uniqueness,
        similarity-count: u0,
        is-uber-for-x: is-derivative,
        timestamp: stacks-block-height,
        validation-status: (if (>= uniqueness uniqueness-threshold) "unique" "derivative")
      }
    )
    
    ;; Update user mappings
    (let
      ((user-count (get-user-idea-count-internal sender)))
      (map-set user-ideas
        { user: sender, index: user-count }
        { idea-id: idea-id }
      )
      (map-set user-idea-count
        { user: sender }
        { count: (+ user-count u1) }
      )
    )
    
    ;; Update global statistics
    (var-set total-ideas (+ idea-id u1))
    (if is-derivative
      (var-set total-uber-for-x (+ (var-get total-uber-for-x) u1))
      false
    )
    
    ;; Update category statistics
    (update-category-stats category uniqueness is-derivative)
    
    (ok idea-id)
  )
)

;; Check uniqueness of an idea description
(define-public (check-uniqueness (description (string-ascii 500)) (category (string-ascii 50)))
  (let
    (
      (uniqueness (calculate-uniqueness description category))
      (is-derivative (check-if-uber-for-x description))
    )
    (ok {
      uniqueness-score: uniqueness,
      is-unique: (>= uniqueness uniqueness-threshold),
      is-uber-for-x: is-derivative,
      status: (if (>= uniqueness uniqueness-threshold) "unique" "derivative")
    })
  )
)

;; Update idea validation status (owner only)
(define-public (update-idea-status (idea-id uint) (new-status (string-ascii 20)))
  (let
    (
      (sender tx-sender)
      (idea (unwrap! (map-get? idea-registry { idea-id: idea-id }) err-idea-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq sender (get owner idea)) err-unauthorized)
    
    ;; Update status
    (map-set idea-registry
      { idea-id: idea-id }
      (merge idea { validation-status: new-status })
    )
    
    (ok true)
  )
)

;; Report similarity between two ideas
(define-public (report-similarity (idea-id-1 uint) (idea-id-2 uint) (similarity-score uint))
  (let
    (
      (idea-1 (unwrap! (map-get? idea-registry { idea-id: idea-id-1 }) err-idea-not-found))
      (idea-2 (unwrap! (map-get? idea-registry { idea-id: idea-id-2 }) err-idea-not-found))
    )
    ;; Validate similarity score
    (asserts! (<= similarity-score u100) err-invalid-input)
    
    ;; Store similarity mapping
    (map-set idea-similarities
      { idea-id-1: idea-id-1, idea-id-2: idea-id-2 }
      { similarity-score: similarity-score }
    )
    
    ;; Update similarity counts
    (map-set idea-registry
      { idea-id: idea-id-1 }
      (merge idea-1 { similarity-count: (+ (get similarity-count idea-1) u1) })
    )
    
    (map-set idea-registry
      { idea-id: idea-id-2 }
      (merge idea-2 { similarity-count: (+ (get similarity-count idea-2) u1) })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get idea details by ID
(define-read-only (get-idea (idea-id uint))
  (map-get? idea-registry { idea-id: idea-id })
)

;; Get user's idea by index
(define-read-only (get-user-idea (user principal) (index uint))
  (match (map-get? user-ideas { user: user, index: index })
    mapping (map-get? idea-registry { idea-id: (get idea-id mapping) })
    none
  )
)

;; Get user's idea count
(define-read-only (get-user-idea-count (user principal))
  (ok (get-user-idea-count-internal user))
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? category-stats { category: category })
)

;; Get similarity between two ideas
(define-read-only (get-similarity (idea-id-1 uint) (idea-id-2 uint))
  (map-get? idea-similarities { idea-id-1: idea-id-1, idea-id-2: idea-id-2 })
)

;; Get keyword occurrence count
(define-read-only (get-keyword-count (keyword (string-ascii 50)))
  (match (map-get? keyword-registry { keyword: keyword })
    entry (some (get occurrence-count entry))
    none
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-ideas: (var-get total-ideas),
    total-uber-for-x: (var-get total-uber-for-x),
    most-common-category: (var-get most-common-category),
    derivative-percentage: (if (> (var-get total-ideas) u0)
      (/ (* (var-get total-uber-for-x) u100) (var-get total-ideas))
      u0
    )
  })
)

;; Check if idea is unique
(define-read-only (is-idea-unique (idea-id uint))
  (match (map-get? idea-registry { idea-id: idea-id })
    idea (ok (>= (get uniqueness-score idea) uniqueness-threshold))
    err-idea-not-found
  )
)

;; Get total ideas count
(define-read-only (get-total-ideas)
  (ok (var-get total-ideas))
)

;; Private Functions

;; Check if description contains "Uber for X" pattern
(define-private (check-if-uber-for-x (description (string-ascii 500)))
  ;; Simple pattern detection - in a real implementation, this would be more sophisticated
  ;; For now, we'll use a heuristic based on description length and common patterns
  (let
    (
      (desc-len (len description))
    )
    ;; Simple heuristic: if description is very short, it's likely a simple derivative
    (or
      (< desc-len u20)
      (< desc-len u30)  ;; Placeholder for actual pattern matching
    )
  )
)

;; Calculate uniqueness score based on category and existing ideas
(define-private (calculate-uniqueness (description (string-ascii 500)) (category (string-ascii 50)))
  (let
    (
      (category-data (map-get? category-stats { category: category }))
      (desc-len (len description))
      (is-derivative (check-if-uber-for-x description))
    )
    (if is-derivative
      ;; Derivative ideas get low uniqueness scores
      u15
      ;; Calculate based on description length and category saturation
      (match category-data
        stats
          (let
            (
              (saturation (get total-ideas stats))
              (base-score u70)
            )
            ;; More ideas in category = lower uniqueness
            (if (> saturation u10)
              (- base-score (min (/ saturation u2) u40))
              base-score
            )
          )
        ;; New category gets high uniqueness
        u85
      )
    )
  )
)

;; Update category statistics
(define-private (update-category-stats (category (string-ascii 50)) (uniqueness uint) (is-derivative bool))
  (match (map-get? category-stats { category: category })
    current-stats
      (let
        (
          (new-total (+ (get total-ideas current-stats) u1))
          (new-uber-count (if is-derivative (+ (get uber-for-x-count current-stats) u1) (get uber-for-x-count current-stats)))
          (current-avg (get avg-uniqueness current-stats))
          (new-avg (/ (+ (* current-avg (get total-ideas current-stats)) uniqueness) new-total))
        )
        (map-set category-stats
          { category: category }
          {
            total-ideas: new-total,
            uber-for-x-count: new-uber-count,
            avg-uniqueness: new-avg
          }
        )
      )
    ;; First idea in this category
    (map-set category-stats
      { category: category }
      {
        total-ideas: u1,
        uber-for-x-count: (if is-derivative u1 u0),
        avg-uniqueness: uniqueness
      }
    )
  )
)

;; Get user idea count (internal helper)
(define-private (get-user-idea-count-internal (user principal))
  (match (map-get? user-idea-count { user: user })
    entry (get count entry)
    u0
  )
)

;; Helper function for minimum of two values
(define-private (min (a uint) (b uint))
  (if (< a b) a b)
)

