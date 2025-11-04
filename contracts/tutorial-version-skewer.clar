;; tutorial-version-skewer
;; Updates screenshots only, leaving commands delightfully obsolete
;;
;; This contract manages tutorial version tracking with screenshot versioning
;; It provides functionality for storing, updating, and querying tutorial versions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-version (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var tutorial-count uint u0)
(define-data-var screenshot-update-count uint u0)
(define-data-var last-update-timestamp uint u0)

;; Data Maps
;; Store tutorial information by ID
(define-map tutorials
  { tutorial-id: uint }
  {
    title: (string-ascii 100),
    screenshot-version: uint,
    command-version: uint,
    creator: principal,
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

;; Track screenshot updates separately
(define-map screenshot-updates
  { update-id: uint }
  {
    tutorial-id: uint,
    old-version: uint,
    new-version: uint,
    updated-by: principal,
    timestamp: uint,
    notes: (string-ascii 200)
  }
)

;; Map tutorial titles to IDs for easy lookup
(define-map tutorial-lookup
  { title: (string-ascii 100) }
  { tutorial-id: uint }
)

;; Track user permissions
(define-map authorized-editors
  { user: principal }
  { is-authorized: bool }
)

;; Private Functions
(define-private (is-authorized (user principal))
  (or 
    (is-eq user contract-owner)
    (default-to false (get is-authorized (map-get? authorized-editors { user: user })))
  )
)

;; Read-only Functions
(define-read-only (get-tutorial (tutorial-id uint))
  (map-get? tutorials { tutorial-id: tutorial-id })
)

(define-read-only (get-tutorial-by-title (title (string-ascii 100)))
  (match (map-get? tutorial-lookup { title: title })
    lookup-data (map-get? tutorials { tutorial-id: (get tutorial-id lookup-data) })
    none
  )
)

(define-read-only (get-screenshot-update (update-id uint))
  (map-get? screenshot-updates { update-id: update-id })
)

(define-read-only (get-tutorial-count)
  (ok (var-get tutorial-count))
)

(define-read-only (get-screenshot-update-count)
  (ok (var-get screenshot-update-count))
)

(define-read-only (get-last-update-timestamp)
  (ok (var-get last-update-timestamp))
)

(define-read-only (is-user-authorized (user principal))
  (ok (is-authorized user))
)

;; Public Functions
(define-public (create-tutorial (title (string-ascii 100)) (initial-screenshot-version uint))
  (let
    (
      (new-id (+ (var-get tutorial-count) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (is-none (map-get? tutorial-lookup { title: title })) err-already-exists)
    
    ;; Create tutorial entry
    (map-set tutorials
      { tutorial-id: new-id }
      {
        title: title,
        screenshot-version: initial-screenshot-version,
        command-version: u1,
        creator: tx-sender,
        created-at: current-time,
        updated-at: current-time,
        is-active: true
      }
    )
    
    ;; Create lookup entry
    (map-set tutorial-lookup
      { title: title }
      { tutorial-id: new-id }
    )
    
    ;; Update counter
    (var-set tutorial-count new-id)
    (var-set last-update-timestamp current-time)
    
    (ok new-id)
  )
)

(define-public (update-screenshot-version (tutorial-id uint) (new-version uint) (notes (string-ascii 200)))
  (let
    (
      (tutorial (unwrap! (map-get? tutorials { tutorial-id: tutorial-id }) err-not-found))
      (old-version (get screenshot-version tutorial))
      (update-id (+ (var-get screenshot-update-count) u1))
      (current-time stacks-block-height)
    )
    ;; Validate
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (get is-active tutorial) err-invalid-version)
    (asserts! (> new-version old-version) err-invalid-version)
    
    ;; Update tutorial
    (map-set tutorials
      { tutorial-id: tutorial-id }
      (merge tutorial {
        screenshot-version: new-version,
        updated-at: current-time
      })
    )
    
    ;; Record the update
    (map-set screenshot-updates
      { update-id: update-id }
      {
        tutorial-id: tutorial-id,
        old-version: old-version,
        new-version: new-version,
        updated-by: tx-sender,
        timestamp: current-time,
        notes: notes
      }
    )
    
    ;; Update counters
    (var-set screenshot-update-count update-id)
    (var-set last-update-timestamp current-time)
    
    (ok update-id)
  )
)

(define-public (toggle-tutorial-status (tutorial-id uint))
  (let
    (
      (tutorial (unwrap! (map-get? tutorials { tutorial-id: tutorial-id }) err-not-found))
      (current-status (get is-active tutorial))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    
    (map-set tutorials
      { tutorial-id: tutorial-id }
      (merge tutorial {
        is-active: (not current-status),
        updated-at: stacks-block-height
      })
    )
    
    (var-set last-update-timestamp stacks-block-height)
    (ok (not current-status))
  )
)

(define-public (authorize-editor (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-editors
      { user: user }
      { is-authorized: true }
    )
    (ok true)
  )
)

(define-public (revoke-editor (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-editors
      { user: user }
      { is-authorized: false }
    )
    (ok true)
  )
)

;; title: tutorial-version-skewer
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

