;; Chamber - Secure Room Management System
;; A smart contract for managing secure chambers with restricted access

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-chamber-secured (err u104))
(define-constant err-chamber-released (err u105))
(define-constant err-invalid-time (err u106))

;; Data Variables
(define-data-var chamber-counter uint u0)

;; Data Maps
(define-map chambers
    { chamber-id: uint }
    {
        keeper: principal,
        title: (string-ascii 50),
        is-secured: bool,
        founded-at: uint,
        last-changed: uint
    }
)

(define-map access-credentials
    { chamber-id: uint, user: principal }
    { 
        can-secure: bool,
        can-release: bool,
        issued-at: uint,
        issued-by: principal
    }
)

(define-map chamber-chronicle
    { chamber-id: uint, sequence: uint }
    {
        operation: (string-ascii 20),
        operator: principal,
        timestamp: uint
    }
)

(define-map chamber-chronicle-counter
    { chamber-id: uint }
    { count: uint }
)

;; Read-Only Functions

(define-read-only (get-chamber (chamber-id uint))
    (ok (map-get? chambers { chamber-id: chamber-id }))
)

(define-read-only (get-chamber-status (chamber-id uint))
    (match (map-get? chambers { chamber-id: chamber-id })
        chamber-data (ok (get is-secured chamber-data))
        (err err-not-found)
    )
)

(define-read-only (get-access-credential (chamber-id uint) (user principal))
    (ok (map-get? access-credentials { chamber-id: chamber-id, user: user }))
)

(define-read-only (get-chamber-counter)
    (ok (var-get chamber-counter))
)

(define-read-only (is-chamber-keeper (chamber-id uint) (user principal))
    (match (map-get? chambers { chamber-id: chamber-id })
        chamber-data (ok (is-eq (get keeper chamber-data) user))
        (err err-not-found)
    )
)

(define-read-only (can-user-secure (chamber-id uint) (user principal))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) (err err-not-found)))
            (credential (map-get? access-credentials { chamber-id: chamber-id, user: user }))
        )
        (ok (or 
            (is-eq (get keeper chamber-data) user)
            (match credential
                cred (get can-secure cred)
                false
            )
        ))
    )
)

(define-read-only (can-user-release (chamber-id uint) (user principal))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) (err err-not-found)))
            (credential (map-get? access-credentials { chamber-id: chamber-id, user: user }))
        )
        (ok (or 
            (is-eq (get keeper chamber-data) user)
            (match credential
                cred (get can-release cred)
                false
            )
        ))
    )
)

(define-read-only (get-chamber-chronicle-entry (chamber-id uint) (sequence uint))
    (ok (map-get? chamber-chronicle { chamber-id: chamber-id, sequence: sequence }))
)

(define-read-only (get-chamber-chronicle-count (chamber-id uint))
    (match (map-get? chamber-chronicle-counter { chamber-id: chamber-id })
        counter (ok (get count counter))
        (ok u0)
    )
)

;; Private Functions

(define-private (record-chronicle (chamber-id uint) (operation (string-ascii 20)))
    (let
        (
            (current-count (match (map-get? chamber-chronicle-counter { chamber-id: chamber-id })
                counter (get count counter)
                u0
            ))
        )
        (map-set chamber-chronicle
            { chamber-id: chamber-id, sequence: current-count }
            {
                operation: operation,
                operator: tx-sender,
                timestamp: stacks-block-height
            }
        )
        (map-set chamber-chronicle-counter
            { chamber-id: chamber-id }
            { count: (+ current-count u1) }
        )
        (ok true)
    )
)

;; Public Functions

(define-public (create-chamber (title (string-ascii 50)))
    (let
        (
            (new-chamber-id (+ (var-get chamber-counter) u1))
        )
        (map-set chambers
            { chamber-id: new-chamber-id }
            {
                keeper: tx-sender,
                title: title,
                is-secured: false,
                founded-at: stacks-block-height,
                last-changed: stacks-block-height
            }
        )
        (var-set chamber-counter new-chamber-id)
        (unwrap! (record-chronicle new-chamber-id "created") (err u999))
        (ok new-chamber-id)
    )
)

(define-public (secure-chamber (chamber-id uint))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) err-not-found))
            (has-credential (unwrap! (can-user-secure chamber-id tx-sender) err-unauthorized))
        )
        (asserts! has-credential err-unauthorized)
        (asserts! (not (get is-secured chamber-data)) err-chamber-secured)
        
        (map-set chambers
            { chamber-id: chamber-id }
            (merge chamber-data { 
                is-secured: true,
                last-changed: stacks-block-height
            })
        )
        (unwrap! (record-chronicle chamber-id "secured") (err u999))
        (ok true)
    )
)

(define-public (release-chamber (chamber-id uint))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) err-not-found))
            (has-credential (unwrap! (can-user-release chamber-id tx-sender) err-unauthorized))
        )
        (asserts! has-credential err-unauthorized)
        (asserts! (get is-secured chamber-data) err-chamber-released)
        
        (map-set chambers
            { chamber-id: chamber-id }
            (merge chamber-data { 
                is-secured: false,
                last-changed: stacks-block-height
            })
        )
        (unwrap! (record-chronicle chamber-id "released") (err u999))
        (ok true)
    )
)

(define-public (issue-clearance (chamber-id uint) (user principal) (can-secure bool) (can-release bool))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) err-not-found))
        )
        (asserts! (is-eq (get keeper chamber-data) tx-sender) err-owner-only)
        
        (map-set access-credentials
            { chamber-id: chamber-id, user: user }
            {
                can-secure: can-secure,
                can-release: can-release,
                issued-at: stacks-block-height,
                issued-by: tx-sender
            }
        )
        (unwrap! (record-chronicle chamber-id "clearance-issued") (err u999))
        (ok true)
    )
)

(define-public (revoke-credential (chamber-id uint) (user principal))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) err-not-found))
        )
        (asserts! (is-eq (get keeper chamber-data) tx-sender) err-owner-only)
        (asserts! (map-delete access-credentials { chamber-id: chamber-id, user: user }) err-not-found)
        (unwrap! (record-chronicle chamber-id "clearance-revoked") (err u999))
        (ok true)
    )
)

(define-public (transfer-keepership (chamber-id uint) (new-keeper principal))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) err-not-found))
        )
        (asserts! (is-eq (get keeper chamber-data) tx-sender) err-owner-only)
        
        (map-set chambers
            { chamber-id: chamber-id }
            (merge chamber-data { 
                keeper: new-keeper,
                last-changed: stacks-block-height
            })
        )
        (unwrap! (record-chronicle chamber-id "keeper-transfer") (err u999))
        (ok true)
    )
)

(define-public (update-chamber-title (chamber-id uint) (new-title (string-ascii 50)))
    (let
        (
            (chamber-data (unwrap! (map-get? chambers { chamber-id: chamber-id }) err-not-found))
        )
        (asserts! (is-eq (get keeper chamber-data) tx-sender) err-owner-only)
        
        (map-set chambers
            { chamber-id: chamber-id }
            (merge chamber-data { 
                title: new-title,
                last-changed: stacks-block-height
            })
        )
        (unwrap! (record-chronicle chamber-id "title-updated") (err u999))
        (ok true)
    )
)