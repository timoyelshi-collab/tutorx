;; TutorX - Blockchain Tutor Marketplace
;; A decentralized marketplace for hiring tutors with verified credentials

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TUTOR-EXISTS (err u101))
(define-constant ERR-TUTOR-NOT-FOUND (err u102))
(define-constant ERR-SESSION-NOT-FOUND (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-INVALID-DURATION (err u105))
(define-constant ERR-TUTOR-NOT-VERIFIED (err u106))
(define-constant ERR-TUTOR-NOT-ACTIVE (err u107))
(define-constant ERR-SESSION-NOT-PENDING (err u108))
(define-constant ERR-SESSION-NOT-ACTIVE (err u109))
(define-constant ERR-INVALID-RATING (err u110))
(define-constant ERR-ALREADY-REVIEWED (err u111))
(define-constant ERR-SESSION-NOT-COMPLETED (err u112))
(define-constant ERR-CANNOT-CANCEL (err u113))
(define-constant ERR-PAYMENT-FAILED (err u114))
(define-constant ERR-INVALID-STATUS (err u115))
(define-constant ERR-SELF-BOOKING (err u116))
(define-constant ERR-ALREADY-COMPLETED (err u117))

;; Minimum hourly rate (0.1 STX)
(define-constant MIN-HOURLY-RATE u100000)

;; Maximum hourly rate (100 STX)
(define-constant MAX-HOURLY-RATE u100000000)

;; Data Variables
(define-data-var session-id-nonce uint u0)
(define-data-var review-id-nonce uint u0)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Data Maps

;; Tutor profiles
(define-map tutors
  principal
  {
    hourly-rate: uint,
    subject: (string-ascii 50),
    is-active: bool,
    is-verified: bool,
    total-sessions: uint,
    total-rating-points: uint,
    registration-block: uint
  }
)

;; Session records
(define-map sessions
  uint
  {
    tutor: principal,
    student: principal,
    subject: (string-ascii 50),
    duration-hours: uint,
    payment-amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint,
    tutor-completed: bool,
    student-completed: bool
  }
)

;; Reviews
(define-map reviews
  uint
  {
    session-id: uint,
    tutor: principal,
    student: principal,
    rating: uint,
    feedback: (string-utf8 500),
    created-at: uint
  }
)

;; Session to review mapping
(define-map session-reviews uint uint)

;; Tutor session history
(define-map tutor-session-list
  { tutor: principal, index: uint }
  uint
)

;; Student session history
(define-map student-session-list
  { student: principal, index: uint }
  uint
)

;; Tutor session count
(define-map tutor-session-count principal uint)

;; Student session count
(define-map student-session-count principal uint)

;; Private Functions

;; Check if caller is contract admin
(define-private (is-contract-admin (caller principal))
  (is-eq caller (var-get contract-admin))
)

;; Calculate payment amount
(define-private (calculate-payment (hourly-rate uint) (duration uint))
  (* hourly-rate duration)
)

;; Add session to tutor history
(define-private (add-tutor-session (tutor principal) (session-id uint))
  (let
    (
      (current-count (default-to u0 (map-get? tutor-session-count tutor)))
    )
    (map-set tutor-session-list { tutor: tutor, index: current-count } session-id)
    (map-set tutor-session-count tutor (+ current-count u1))
    true
  )
)

;; Add session to student history
(define-private (add-student-session (student principal) (session-id uint))
  (let
    (
      (current-count (default-to u0 (map-get? student-session-count student)))
    )
    (map-set student-session-list { student: student, index: current-count } session-id)
    (map-set student-session-count student (+ current-count u1))
    true
  )
)

;; Update tutor statistics after review
(define-private (update-tutor-stats (tutor principal) (rating uint))
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tutor) false))
      (new-total-points (+ (get total-rating-points tutor-data) rating))
      (new-total-sessions (+ (get total-sessions tutor-data) u1))
    )
    (map-set tutors tutor
      (merge tutor-data
        {
          total-sessions: new-total-sessions,
          total-rating-points: new-total-points
        }
      )
    )
    true
  )
)

;; Public Functions

;; Register as a tutor
(define-public (register-tutor (hourly-rate uint) (subject (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    ;; Check if tutor already exists
    (asserts! (is-none (map-get? tutors caller)) ERR-TUTOR-EXISTS)
    
    ;; Validate hourly rate
    (asserts! (>= hourly-rate MIN-HOURLY-RATE) ERR-INVALID-AMOUNT)
    (asserts! (<= hourly-rate MAX-HOURLY-RATE) ERR-INVALID-AMOUNT)
    
    ;; Create tutor profile
    (map-set tutors caller
      {
        hourly-rate: hourly-rate,
        subject: subject,
        is-active: true,
        is-verified: false,
        total-sessions: u0,
        total-rating-points: u0,
        registration-block: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Update tutor hourly rate
(define-public (update-tutor-rate (new-rate uint))
  (let
    (
      (caller tx-sender)
      (tutor-data (unwrap! (map-get? tutors caller) ERR-TUTOR-NOT-FOUND))
    )
    ;; Validate rate
    (asserts! (>= new-rate MIN-HOURLY-RATE) ERR-INVALID-AMOUNT)
    (asserts! (<= new-rate MAX-HOURLY-RATE) ERR-INVALID-AMOUNT)
    
    ;; Update rate
    (map-set tutors caller
      (merge tutor-data { hourly-rate: new-rate })
    )
    (ok true)
  )
)

;; Update tutor active status
(define-public (update-tutor-status (is-active bool))
  (let
    (
      (caller tx-sender)
      (tutor-data (unwrap! (map-get? tutors caller) ERR-TUTOR-NOT-FOUND))
    )
    (map-set tutors caller
      (merge tutor-data { is-active: is-active })
    )
    (ok true)
  )
)

;; Admin verifies tutor
(define-public (verify-tutor (tutor principal))
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tutor) ERR-TUTOR-NOT-FOUND))
    )
    ;; Check admin authorization
    (asserts! (is-contract-admin tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Verify tutor
    (map-set tutors tutor
      (merge tutor-data { is-verified: true })
    )
    (ok true)
  )
)

;; Book a tutoring session
(define-public (book-session (tutor principal) (subject (string-ascii 50)) (duration-hours uint))
  (let
    (
      (caller tx-sender)
      (tutor-data (unwrap! (map-get? tutors tutor) ERR-TUTOR-NOT-FOUND))
      (session-id (var-get session-id-nonce))
      (payment-amount (calculate-payment (get hourly-rate tutor-data) duration-hours))
    )
    ;; Validate booking
    (asserts! (not (is-eq caller tutor)) ERR-SELF-BOOKING)
    (asserts! (get is-verified tutor-data) ERR-TUTOR-NOT-VERIFIED)
    (asserts! (get is-active tutor-data) ERR-TUTOR-NOT-ACTIVE)
    (asserts! (> duration-hours u0) ERR-INVALID-DURATION)
    (asserts! (> payment-amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer payment to contract (escrow)
    (unwrap! (stx-transfer? payment-amount caller (as-contract tx-sender)) ERR-PAYMENT-FAILED)
    
    ;; Create session
    (map-set sessions session-id
      {
        tutor: tutor,
        student: caller,
        subject: subject,
        duration-hours: duration-hours,
        payment-amount: payment-amount,
        status: "pending",
        created-at: stacks-block-height,
        completed-at: u0,
        tutor-completed: false,
        student-completed: false
      }
    )
    
    ;; Update histories
    (add-tutor-session tutor session-id)
    (add-student-session caller session-id)
    
    ;; Increment session ID
    (var-set session-id-nonce (+ session-id u1))
    
    (ok session-id)
  )
)

;; Tutor marks session as completed
(define-public (complete-session (session-id uint))
  (let
    (
      (caller tx-sender)
      (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
    )
    ;; Validate
    (asserts! (is-eq caller (get tutor session-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status session-data) "pending") ERR-SESSION-NOT-PENDING)
    
    ;; Update session
    (map-set sessions session-id
      (merge session-data
        {
          tutor-completed: true,
          status: "active"
        }
      )
    )
    (ok true)
  )
)

;; Student confirms completion and releases payment
(define-public (confirm-completion (session-id uint))
  (let
    (
      (caller tx-sender)
      (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
      (tutor (get tutor session-data))
      (payment (get payment-amount session-data))
    )
    ;; Validate
    (asserts! (is-eq caller (get student session-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status session-data) "active") ERR-SESSION-NOT-ACTIVE)
    (asserts! (get tutor-completed session-data) ERR-SESSION-NOT-ACTIVE)
    
    ;; Release payment to tutor
    (unwrap! (as-contract (stx-transfer? payment tx-sender tutor)) ERR-PAYMENT-FAILED)
    
    ;; Update session
    (map-set sessions session-id
      (merge session-data
        {
          student-completed: true,
          status: "completed",
          completed-at: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Cancel session before it starts
(define-public (cancel-session (session-id uint))
  (let
    (
      (caller tx-sender)
      (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
      (student (get student session-data))
      (payment (get payment-amount session-data))
    )
    ;; Validate - only student can cancel, only if pending
    (asserts! (is-eq caller student) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status session-data) "pending") ERR-CANNOT-CANCEL)
    
    ;; Refund payment to student
    (unwrap! (as-contract (stx-transfer? payment tx-sender student)) ERR-PAYMENT-FAILED)
    
    ;; Update session
    (map-set sessions session-id
      (merge session-data
        {
          status: "cancelled",
          completed-at: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Raise a dispute
(define-public (dispute-session (session-id uint))
  (let
    (
      (caller tx-sender)
      (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
    )
    ;; Validate - either party can dispute active session
    (asserts!
      (or
        (is-eq caller (get tutor session-data))
        (is-eq caller (get student session-data))
      )
      ERR-NOT-AUTHORIZED
    )
    (asserts! (is-eq (get status session-data) "active") ERR-SESSION-NOT-ACTIVE)
    
    ;; Update session status
    (map-set sessions session-id
      (merge session-data { status: "disputed" })
    )
    (ok true)
  )
)

;; Admin resolves dispute
(define-public (resolve-dispute (session-id uint) (refund-to-student bool))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
      (payment (get payment-amount session-data))
      (tutor (get tutor session-data))
      (student (get student session-data))
    )
    ;; Check admin authorization
    (asserts! (is-contract-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status session-data) "disputed") ERR-INVALID-STATUS)
    
    ;; Transfer payment based on resolution
    (if refund-to-student
      (unwrap! (as-contract (stx-transfer? payment tx-sender student)) ERR-PAYMENT-FAILED)
      (unwrap! (as-contract (stx-transfer? payment tx-sender tutor)) ERR-PAYMENT-FAILED)
    )
    
    ;; Update session
    (map-set sessions session-id
      (merge session-data
        {
          status: "resolved",
          completed-at: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Submit a review for completed session
(define-public (submit-review (session-id uint) (rating uint) (feedback (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
      (review-id (var-get review-id-nonce))
      (tutor (get tutor session-data))
    )
    ;; Validate
    (asserts! (is-eq caller (get student session-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status session-data) "completed") ERR-SESSION-NOT-COMPLETED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    (asserts! (is-none (map-get? session-reviews session-id)) ERR-ALREADY-REVIEWED)
    
    ;; Create review
    (map-set reviews review-id
      {
        session-id: session-id,
        tutor: tutor,
        student: caller,
        rating: rating,
        feedback: feedback,
        created-at: stacks-block-height
      }
    )
    
    ;; Link session to review
    (map-set session-reviews session-id review-id)
    
    ;; Update tutor statistics
    (update-tutor-stats tutor rating)
    
    ;; Increment review ID
    (var-set review-id-nonce (+ review-id u1))
    
    (ok review-id)
  )
)

;; Read-Only Functions

;; Get tutor profile
(define-read-only (get-tutor (tutor principal))
  (map-get? tutors tutor)
)

;; Get session details
(define-read-only (get-session (session-id uint))
  (map-get? sessions session-id)
)

;; Get review
(define-read-only (get-review (review-id uint))
  (map-get? reviews review-id)
)

;; Get review by session
(define-read-only (get-session-review (session-id uint))
  (match (map-get? session-reviews session-id)
    review-id (map-get? reviews review-id)
    none
  )
)

;; Check if tutor is verified
(define-read-only (is-tutor-verified (tutor principal))
  (match (map-get? tutors tutor)
    tutor-data (ok (get is-verified tutor-data))
    ERR-TUTOR-NOT-FOUND
  )
)

;; Get tutor average rating
(define-read-only (get-tutor-average-rating (tutor principal))
  (match (map-get? tutors tutor)
    tutor-data
      (let
        (
          (total-sessions (get total-sessions tutor-data))
          (total-points (get total-rating-points tutor-data))
        )
        (if (> total-sessions u0)
          (ok (/ total-points total-sessions))
          (ok u0)
        )
      )
    ERR-TUTOR-NOT-FOUND
  )
)

;; Get tutor session by index
(define-read-only (get-tutor-session (tutor principal) (index uint))
  (map-get? tutor-session-list { tutor: tutor, index: index })
)

;; Get student session by index
(define-read-only (get-student-session (student principal) (index uint))
  (map-get? student-session-list { student: student, index: index })
)

;; Get tutor total sessions count
(define-read-only (get-tutor-session-count (tutor principal))
  (default-to u0 (map-get? tutor-session-count tutor))
)

;; Get student total sessions count
(define-read-only (get-student-session-count (student principal))
  (default-to u0 (map-get? student-session-count student))
)

;; Get contract admin
(define-read-only (get-contract-admin)
  (ok (var-get contract-admin))
)

;; Get current session ID nonce
(define-read-only (get-session-nonce)
  (ok (var-get session-id-nonce))
)

;; Get current review ID nonce
(define-read-only (get-review-nonce)
  (ok (var-get review-id-nonce))
)

;; title: tutorx-marketplace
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

