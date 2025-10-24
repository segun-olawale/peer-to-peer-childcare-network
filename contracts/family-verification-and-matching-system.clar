;; Family Verification and Matching System
;; Manages family profiles, background checks, childcare preferences, and safety protocols

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-not-verified (err u105))

;; Data Variables
(define-data-var family-id-nonce uint u0)
(define-data-var background-check-id-nonce uint u0)
(define-data-var reference-id-nonce uint u0)
(define-data-var safety-assessment-id-nonce uint u0)

;; Data Maps
(define-map families
  { family-id: uint }
  {
    owner: principal,
    family-name: (string-ascii 100),
    address: (string-ascii 200),
    contact-email: (string-ascii 100),
    contact-phone: (string-ascii 20),
    num-children: uint,
    verified: bool,
    registration-block: uint,
    active: bool
  }
)

(define-map background-checks
  { check-id: uint }
  {
    family-id: uint,
    check-type: (string-ascii 50),
    status: (string-ascii 20),
    verified-by: principal,
    verification-date: uint,
    expiry-date: uint,
    notes: (string-ascii 500)
  }
)

(define-map references
  { reference-id: uint }
  {
    family-id: uint,
    reference-name: (string-ascii 100),
    reference-contact: (string-ascii 100),
    relationship: (string-ascii 50),
    verified: bool,
    verification-date: uint,
    rating: uint
  }
)

(define-map safety-assessments
  { assessment-id: uint }
  {
    family-id: uint,
    assessment-type: (string-ascii 100),
    assessor: principal,
    assessment-date: uint,
    score: uint,
    passed: bool,
    notes: (string-ascii 500)
  }
)

(define-map child-profiles
  { family-id: uint, child-index: uint }
  {
    child-name: (string-ascii 100),
    age: uint,
    special-needs: (string-ascii 500),
    medical-info: (string-ascii 500),
    allergies: (string-ascii 300),
    emergency-contact: (string-ascii 100)
  }
)

(define-map family-preferences
  { family-id: uint }
  {
    preferred-age-range-min: uint,
    preferred-age-range-max: uint,
    max-children-per-session: uint,
    preferred-days: (string-ascii 100),
    special-requirements: (string-ascii 500)
  }
)

(define-map family-matches
  { family-id-1: uint, family-id-2: uint }
  {
    match-score: uint,
    match-date: uint,
    status: (string-ascii 20),
    approved: bool
  }
)

;; Read-only functions
(define-read-only (get-family (family-id uint))
  (map-get? families { family-id: family-id })
)

(define-read-only (get-background-check (check-id uint))
  (map-get? background-checks { check-id: check-id })
)

(define-read-only (get-reference (reference-id uint))
  (map-get? references { reference-id: reference-id })
)

(define-read-only (get-safety-assessment (assessment-id uint))
  (map-get? safety-assessments { assessment-id: assessment-id })
)

(define-read-only (get-child-profile (family-id uint) (child-index uint))
  (map-get? child-profiles { family-id: family-id, child-index: child-index })
)

(define-read-only (get-family-preferences (family-id uint))
  (map-get? family-preferences { family-id: family-id })
)

(define-read-only (get-family-match (family-id-1 uint) (family-id-2 uint))
  (map-get? family-matches { family-id-1: family-id-1, family-id-2: family-id-2 })
)

(define-read-only (is-family-verified (family-id uint))
  (match (map-get? families { family-id: family-id })
    family-data (ok (get verified family-data))
    (err err-not-found)
  )
)

(define-read-only (get-family-id-nonce)
  (ok (var-get family-id-nonce))
)

;; Public functions
(define-public (register-family 
    (family-name (string-ascii 100))
    (address (string-ascii 200))
    (contact-email (string-ascii 100))
    (contact-phone (string-ascii 20))
    (num-children uint)
  )
  (let
    (
      (new-family-id (+ (var-get family-id-nonce) u1))
    )
    (asserts! (is-none (map-get? families { family-id: new-family-id })) err-already-exists)
    (map-set families
      { family-id: new-family-id }
      {
        owner: tx-sender,
        family-name: family-name,
        address: address,
        contact-email: contact-email,
        contact-phone: contact-phone,
        num-children: num-children,
        verified: false,
        registration-block: stacks-block-height,
        active: true
      }
    )
    (var-set family-id-nonce new-family-id)
    (ok new-family-id)
  )
)

(define-public (add-background-check
    (family-id uint)
    (check-type (string-ascii 50))
    (status (string-ascii 20))
    (expiry-date uint)
    (notes (string-ascii 500))
  )
  (let
    (
      (new-check-id (+ (var-get background-check-id-nonce) u1))
    )
    (asserts! (is-some (map-get? families { family-id: family-id })) err-not-found)
    (map-set background-checks
      { check-id: new-check-id }
      {
        family-id: family-id,
        check-type: check-type,
        status: status,
        verified-by: tx-sender,
        verification-date: stacks-block-height,
        expiry-date: expiry-date,
        notes: notes
      }
    )
    (var-set background-check-id-nonce new-check-id)
    (ok new-check-id)
  )
)

(define-public (add-reference
    (family-id uint)
    (reference-name (string-ascii 100))
    (reference-contact (string-ascii 100))
    (relationship (string-ascii 50))
    (rating uint)
  )
  (let
    (
      (new-reference-id (+ (var-get reference-id-nonce) u1))
    )
    (asserts! (is-some (map-get? families { family-id: family-id })) err-not-found)
    (asserts! (<= rating u10) err-invalid-status)
    (map-set references
      { reference-id: new-reference-id }
      {
        family-id: family-id,
        reference-name: reference-name,
        reference-contact: reference-contact,
        relationship: relationship,
        verified: false,
        verification-date: u0,
        rating: rating
      }
    )
    (var-set reference-id-nonce new-reference-id)
    (ok new-reference-id)
  )
)

(define-public (verify-reference (reference-id uint))
  (let
    (
      (reference-data (unwrap! (map-get? references { reference-id: reference-id }) err-not-found))
    )
    (map-set references
      { reference-id: reference-id }
      (merge reference-data { verified: true, verification-date: stacks-block-height })
    )
    (ok true)
  )
)

(define-public (add-safety-assessment
    (family-id uint)
    (assessment-type (string-ascii 100))
    (score uint)
    (passed bool)
    (notes (string-ascii 500))
  )
  (let
    (
      (new-assessment-id (+ (var-get safety-assessment-id-nonce) u1))
    )
    (asserts! (is-some (map-get? families { family-id: family-id })) err-not-found)
    (asserts! (<= score u100) err-invalid-status)
    (map-set safety-assessments
      { assessment-id: new-assessment-id }
      {
        family-id: family-id,
        assessment-type: assessment-type,
        assessor: tx-sender,
        assessment-date: stacks-block-height,
        score: score,
        passed: passed,
        notes: notes
      }
    )
    (var-set safety-assessment-id-nonce new-assessment-id)
    (ok new-assessment-id)
  )
)

(define-public (add-child-profile
    (family-id uint)
    (child-index uint)
    (child-name (string-ascii 100))
    (age uint)
    (special-needs (string-ascii 500))
    (medical-info (string-ascii 500))
    (allergies (string-ascii 300))
    (emergency-contact (string-ascii 100))
  )
  (let
    (
      (family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner family-data)) err-unauthorized)
    (map-set child-profiles
      { family-id: family-id, child-index: child-index }
      {
        child-name: child-name,
        age: age,
        special-needs: special-needs,
        medical-info: medical-info,
        allergies: allergies,
        emergency-contact: emergency-contact
      }
    )
    (ok true)
  )
)

(define-public (set-family-preferences
    (family-id uint)
    (preferred-age-range-min uint)
    (preferred-age-range-max uint)
    (max-children-per-session uint)
    (preferred-days (string-ascii 100))
    (special-requirements (string-ascii 500))
  )
  (let
    (
      (family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner family-data)) err-unauthorized)
    (map-set family-preferences
      { family-id: family-id }
      {
        preferred-age-range-min: preferred-age-range-min,
        preferred-age-range-max: preferred-age-range-max,
        max-children-per-session: max-children-per-session,
        preferred-days: preferred-days,
        special-requirements: special-requirements
      }
    )
    (ok true)
  )
)

(define-public (create-family-match
    (family-id-1 uint)
    (family-id-2 uint)
    (match-score uint)
  )
  (begin
    (asserts! (is-some (map-get? families { family-id: family-id-1 })) err-not-found)
    (asserts! (is-some (map-get? families { family-id: family-id-2 })) err-not-found)
    (asserts! (<= match-score u100) err-invalid-status)
    (map-set family-matches
      { family-id-1: family-id-1, family-id-2: family-id-2 }
      {
        match-score: match-score,
        match-date: stacks-block-height,
        status: "pending",
        approved: false
      }
    )
    (ok true)
  )
)

(define-public (approve-family-match (family-id-1 uint) (family-id-2 uint))
  (let
    (
      (match-data (unwrap! (map-get? family-matches { family-id-1: family-id-1, family-id-2: family-id-2 }) err-not-found))
      (family-1 (unwrap! (map-get? families { family-id: family-id-1 }) err-not-found))
      (family-2 (unwrap! (map-get? families { family-id: family-id-2 }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get owner family-1)) (is-eq tx-sender (get owner family-2))) err-unauthorized)
    (map-set family-matches
      { family-id-1: family-id-1, family-id-2: family-id-2 }
      (merge match-data { status: "approved", approved: true })
    )
    (ok true)
  )
)

(define-public (verify-family (family-id uint))
  (let
    (
      (family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set families
      { family-id: family-id }
      (merge family-data { verified: true })
    )
    (ok true)
  )
)

(define-public (deactivate-family (family-id uint))
  (let
    (
      (family-data (unwrap! (map-get? families { family-id: family-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner family-data)) err-unauthorized)
    (map-set families
      { family-id: family-id }
      (merge family-data { active: false })
    )
    (ok true)
  )
)

;; title: family-verification-and-matching-system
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

