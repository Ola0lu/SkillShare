;; SkillShare - Freelancer skill verification and portfolio credentialing system
;; Professionals earn tokens through verified skill endorsements and quality work reviews

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_INPUT (err u103))
(define-constant ERR_ALREADY_VERIFIED (err u104))
(define-constant ERR_ALREADY_RATED (err u105))
(define-constant ERR_SELF_RATING (err u106))
(define-constant ERR_EMPTY_STRING (err u107))
(define-constant ERR_INVALID_RATING (err u108))
(define-constant ERR_INVALID_PROJECT_ID (err u109))
(define-constant ERR_EMPTY_HASH (err u110))

;; Constants
(define-constant MAX_RATING u5)
(define-constant COMPLETION_REWARD u15)
(define-constant EXCELLENCE_REWARD u30)
(define-constant MASTERY_REWARD u50)

;; Data maps
(define-map freelancers
  { freelancer-id: principal }
  { name: (string-ascii 50), specialty: (string-ascii 20), reputation: uint, tokens: uint, certified: bool }
)

(define-map portfolios
  { project-id: uint }
  { 
    creator: principal, 
    title: (string-ascii 500), 
    work-hash: (buff 32),
    timestamp: uint, 
    completed: bool,
    review-count: uint,
    endorsement-count: uint,
    quality-rating: uint,
    rating-count: uint
  }
)

(define-map portfolio-reviews
  { project-id: uint, reviewer: principal }
  { reviewed: bool }
)

(define-map skill-endorsements
  { project-id: uint, endorser: principal }
  { endorsement-level: uint, endorsement-date: uint }
)

(define-map quality-ratings
  { project-id: uint, rater: principal }
  { rating: uint }
)

;; Variables
(define-data-var next-project-id uint u1)
(define-data-var action-counter uint u0)

;; Helper functions
(define-private (is-valid-project-id (project-id uint))
  (< project-id (var-get next-project-id))
)

;; Freelancer functions
(define-public (register-freelancer (name (string-ascii 50)) (specialty (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (> (len name) u0) ERR_EMPTY_STRING)
    (asserts! (or (is-eq specialty "design") (is-eq specialty "development") (is-eq specialty "marketing")) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? freelancers {freelancer-id: caller})) ERR_ALREADY_EXISTS)
    (ok (map-set freelancers 
      {freelancer-id: caller} 
      {name: name, specialty: specialty, reputation: u0, tokens: u100, certified: false}))
  )
)

(define-public (update-freelancer (name (string-ascii 50)) (specialty (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (> (len name) u0) ERR_EMPTY_STRING)
    (asserts! (or (is-eq specialty "design") (is-eq specialty "development") (is-eq specialty "marketing")) ERR_INVALID_INPUT)
    (asserts! (is-some (map-get? freelancers {freelancer-id: caller})) ERR_NOT_FOUND)
    (ok (map-set freelancers 
      {freelancer-id: caller} 
      (merge (unwrap! (map-get? freelancers {freelancer-id: caller}) ERR_NOT_FOUND)
             {name: name, specialty: specialty})))
  )
)

;; Portfolio functions
(define-public (submit-portfolio (title (string-ascii 500)) (work-hash (buff 32)))
  (let ((caller tx-sender)
        (project-id (var-get next-project-id)))
    (asserts! (> (len title) u0) ERR_EMPTY_STRING)
    (asserts! (> (len work-hash) u0) ERR_EMPTY_HASH)
    (asserts! (is-some (map-get? freelancers {freelancer-id: caller})) ERR_NOT_FOUND)
    (var-set action-counter (+ (var-get action-counter) u1))
    
    (map-set portfolios 
      {project-id: project-id} 
      { 
        creator: caller, 
        title: title, 
        work-hash: work-hash,
        timestamp: (var-get action-counter), 
        completed: false,
        review-count: u0,
        endorsement-count: u0,
        quality-rating: u0,
        rating-count: u0
      })
    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

(define-public (review-portfolio (project-id uint))
  (let ((caller tx-sender))
    (asserts! (is-valid-project-id project-id) ERR_INVALID_PROJECT_ID)
    (asserts! (is-some (map-get? freelancers {freelancer-id: caller})) ERR_NOT_FOUND)
    (asserts! (is-some (map-get? portfolios {project-id: project-id})) ERR_NOT_FOUND)
    
    (let ((portfolio (unwrap! (map-get? portfolios {project-id: project-id}) ERR_NOT_FOUND)))
      (asserts! (not (is-eq caller (get creator portfolio))) ERR_SELF_RATING)
      (asserts! (is-none (map-get? portfolio-reviews {project-id: project-id, reviewer: caller})) ERR_ALREADY_VERIFIED)
      
      (map-set portfolio-reviews 
        {project-id: project-id, reviewer: caller} 
        {reviewed: true})
      
      (let ((new-review-count (+ (get review-count portfolio) u1))
            (portfolio-creator (unwrap! (map-get? freelancers {freelancer-id: (get creator portfolio)}) ERR_NOT_FOUND))
            (reviewer-freelancer (unwrap! (map-get? freelancers {freelancer-id: caller}) ERR_NOT_FOUND)))
        
        (map-set portfolios 
          {project-id: project-id} 
          (merge portfolio {
            review-count: new-review-count,
            completed: (>= new-review-count u3)
          }))
        
        (map-set freelancers 
          {freelancer-id: caller} 
          (merge reviewer-freelancer {
            tokens: (+ (get tokens reviewer-freelancer) u5),
            reputation: (+ (get reputation reviewer-freelancer) u1)
          }))
        
        (if (and (>= new-review-count u3) (not (get completed portfolio)))
          (map-set freelancers 
            {freelancer-id: (get creator portfolio)} 
            (merge portfolio-creator {
              tokens: (+ (get tokens portfolio-creator) MASTERY_REWARD),
              reputation: (+ (get reputation portfolio-creator) u10),
              certified: true
            }))
          true)
        
        (ok new-review-count)
      )
    )
  )
)

(define-public (endorse-skill (project-id uint) (endorsement-level uint))
  (let ((caller tx-sender))
    (asserts! (is-valid-project-id project-id) ERR_INVALID_PROJECT_ID)
    (asserts! (> endorsement-level u0) ERR_INVALID_INPUT)
    (asserts! (is-some (map-get? freelancers {freelancer-id: caller})) ERR_NOT_FOUND)
    (asserts! (is-some (map-get? portfolios {project-id: project-id})) ERR_NOT_FOUND)
    
    (let ((portfolio (unwrap! (map-get? portfolios {project-id: project-id}) ERR_NOT_FOUND)))
      (asserts! (get completed portfolio) ERR_UNAUTHORIZED)
      
      (map-set skill-endorsements 
        {project-id: project-id, endorser: caller} 
        {endorsement-level: endorsement-level, endorsement-date: (var-get action-counter)})
      
      (let ((new-endorsement-count (+ (get endorsement-count portfolio) endorsement-level))
            (portfolio-creator (unwrap! (map-get? freelancers {freelancer-id: (get creator portfolio)}) ERR_NOT_FOUND)))
        
        (map-set portfolios 
          {project-id: project-id} 
          (merge portfolio {endorsement-count: new-endorsement-count}))
        
        (map-set freelancers 
          {freelancer-id: (get creator portfolio)} 
          (merge portfolio-creator {
            tokens: (+ (get tokens portfolio-creator) (* COMPLETION_REWARD endorsement-level))
          }))
        
        (ok new-endorsement-count)
      )
    )
  )
)

(define-public (rate-work-quality (project-id uint) (rating uint))
  (let ((caller tx-sender))
    (asserts! (is-valid-project-id project-id) ERR_INVALID_PROJECT_ID)
    (asserts! (and (>= rating u1) (<= rating MAX_RATING)) ERR_INVALID_RATING)
    (asserts! (is-some (map-get? freelancers {freelancer-id: caller})) ERR_NOT_FOUND)
    (asserts! (is-some (map-get? portfolios {project-id: project-id})) ERR_NOT_FOUND)
    
    (let ((portfolio (unwrap! (map-get? portfolios {project-id: project-id}) ERR_NOT_FOUND)))
      (asserts! (not (is-eq caller (get creator portfolio))) ERR_SELF_RATING)
      (asserts! (is-none (map-get? quality-ratings {project-id: project-id, rater: caller})) ERR_ALREADY_RATED)
      
      (map-set quality-ratings 
        {project-id: project-id, rater: caller} 
        {rating: rating})
      
      (let ((current-total-rating (* (get quality-rating portfolio) (get rating-count portfolio)))
            (new-rating-count (+ (get rating-count portfolio) u1))
            (new-total-rating (+ current-total-rating rating))
            (new-average-rating (/ new-total-rating new-rating-count))
            (portfolio-creator (unwrap! (map-get? freelancers {freelancer-id: (get creator portfolio)}) ERR_NOT_FOUND))
            (rater-freelancer (unwrap! (map-get? freelancers {freelancer-id: caller}) ERR_NOT_FOUND)))
        
        (map-set portfolios 
          {project-id: project-id} 
          (merge portfolio {
            quality-rating: new-average-rating,
            rating-count: new-rating-count
          }))
        
        (map-set freelancers 
          {freelancer-id: caller} 
          (merge rater-freelancer {
            tokens: (+ (get tokens rater-freelancer) u2),
            reputation: (+ (get reputation rater-freelancer) u1)
          }))
        
        (if (>= rating u4)
          (map-set freelancers 
            {freelancer-id: (get creator portfolio)} 
            (merge portfolio-creator {
              tokens: (+ (get tokens portfolio-creator) EXCELLENCE_REWARD),
              reputation: (+ (get reputation portfolio-creator) u5)
            }))
          true)
        
        (ok new-average-rating)
      )
    )
  )
)

;; Read-only functions
(define-read-only (get-freelancer-info (freelancer-id principal))
  (map-get? freelancers {freelancer-id: freelancer-id})
)

(define-read-only (get-portfolio (project-id uint))
  (map-get? portfolios {project-id: project-id})
)

(define-read-only (get-portfolio-review (project-id uint) (reviewer principal))
  (map-get? portfolio-reviews {project-id: project-id, reviewer: reviewer})
)

(define-read-only (get-skill-endorsement (project-id uint) (endorser principal))
  (map-get? skill-endorsements {project-id: project-id, endorser: endorser})
)

(define-read-only (get-quality-rating (project-id uint) (rater principal))
  (map-get? quality-ratings {project-id: project-id, rater: rater})
)

(define-read-only (get-total-portfolios)
  (- (var-get next-project-id) u1)
)