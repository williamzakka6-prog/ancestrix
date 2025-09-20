;; Heritage Registry Contract - NFT Ancestral Lineage System
;; Manages verified family heritage records with NFT functionality

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_HERITAGE_NOT_FOUND (err u101))
(define-constant ERR_HERITAGE_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_METADATA (err u103))
(define-constant ERR_NOT_HERITAGE_OWNER (err u104))
(define-constant ERR_HERITAGE_ALREADY_VERIFIED (err u105))
(define-constant ERR_VALIDATOR_NOT_AUTHORIZED (err u106))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u107))
(define-constant ERR_TRANSFER_FAILED (err u108))

;; Data Variables
(define-data-var heritage-id-counter uint u1)
(define-data-var registration-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var contract-balance uint u0)

;; Data Maps
(define-map heritage-records
    { heritage-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        birth-year: uint,
        birth-location: (string-ascii 100),
        metadata-uri: (string-ascii 200),
        verified: bool,
        verifier: (optional principal),
        registration-timestamp: uint,
        verification-timestamp: (optional uint)
    }
)

(define-map heritage-owners
    { owner: principal }
    { heritage-count: uint }
)

(define-map authorized-validators
    { validator: principal }
    { authorized: bool, reputation-score: uint }
)

(define-map heritage-verification-history
    { heritage-id: uint }
    { verification-attempts: uint, last-attempt: uint }
)

(define-map owner-to-heritage-ids
    { owner: principal, index: uint }
    { heritage-id: uint }
)

;; NFT Definition
(define-non-fungible-token heritage-nft uint)

;; Public Functions

;; Register a new heritage record
(define-public (register-heritage 
    (name (string-ascii 100))
    (birth-year uint)
    (birth-location (string-ascii 100))
    (metadata-uri (string-ascii 200))
)
    (let 
        (
            (heritage-id (var-get heritage-id-counter))
            (caller tx-sender)
            (current-time stacks-block-height)
            (fee (var-get registration-fee))
        )
        ;; Validate input parameters
        (asserts! (> (len name) u0) ERR_INVALID_METADATA)
        (asserts! (> birth-year u1800) ERR_INVALID_METADATA)
        (asserts! (< birth-year u2100) ERR_INVALID_METADATA)
        (asserts! (> (len birth-location) u0) ERR_INVALID_METADATA)
        
        ;; Process payment
        (try! (stx-transfer? fee caller CONTRACT_OWNER))
        (var-set contract-balance (+ (var-get contract-balance) fee))
        
        ;; Create heritage record
        (map-set heritage-records
            { heritage-id: heritage-id }
            {
                owner: caller,
                name: name,
                birth-year: birth-year,
                birth-location: birth-location,
                metadata-uri: metadata-uri,
                verified: false,
                verifier: none,
                registration-timestamp: current-time,
                verification-timestamp: none
            }
        )
        
        ;; Mint NFT
        (try! (nft-mint? heritage-nft heritage-id caller))
        
        ;; Update owner heritage count
        (let ((current-count (default-to u0 (get heritage-count (map-get? heritage-owners { owner: caller })))))
            (map-set heritage-owners 
                { owner: caller }
                { heritage-count: (+ current-count u1) }
            )
            (map-set owner-to-heritage-ids
                { owner: caller, index: current-count }
                { heritage-id: heritage-id }
            )
        )
        
        ;; Initialize verification history
        (map-set heritage-verification-history
            { heritage-id: heritage-id }
            { verification-attempts: u0, last-attempt: u0 }
        )
        
        ;; Increment counter
        (var-set heritage-id-counter (+ heritage-id u1))
        
        (ok heritage-id)
    )
)

;; Verify a heritage record (only authorized validators)
(define-public (verify-heritage (heritage-id uint))
    (let 
        (
            (heritage-data (unwrap! (map-get? heritage-records { heritage-id: heritage-id }) ERR_HERITAGE_NOT_FOUND))
            (validator tx-sender)
            (current-time stacks-block-height)
            (validator-info (map-get? authorized-validators { validator: validator }))
        )
        ;; Check if validator is authorized
        (asserts! (and (is-some validator-info) 
                      (get authorized (unwrap-panic validator-info))) 
                  ERR_VALIDATOR_NOT_AUTHORIZED)
        
        ;; Check if heritage is not already verified
        (asserts! (not (get verified heritage-data)) ERR_HERITAGE_ALREADY_VERIFIED)
        
        ;; Update heritage record as verified
        (map-set heritage-records
            { heritage-id: heritage-id }
            (merge heritage-data {
                verified: true,
                verifier: (some validator),
                verification-timestamp: (some current-time)
            })
        )
        
        ;; Update verification history
        (let ((history (unwrap! (map-get? heritage-verification-history { heritage-id: heritage-id }) ERR_HERITAGE_NOT_FOUND)))
            (map-set heritage-verification-history
                { heritage-id: heritage-id }
                {
                    verification-attempts: (+ (get verification-attempts history) u1),
                    last-attempt: current-time
                }
            )
        )
        
        ;; Update validator reputation
        (map-set authorized-validators
            { validator: validator }
            (merge (unwrap-panic validator-info) {
                reputation-score: (+ (get reputation-score (unwrap-panic validator-info)) u10)
            })
        )
        
        (ok true)
    )
)

;; Transfer heritage NFT
(define-public (transfer-heritage (heritage-id uint) (sender principal) (recipient principal))
    (let 
        (
            (heritage-data (unwrap! (map-get? heritage-records { heritage-id: heritage-id }) ERR_HERITAGE_NOT_FOUND))
        )
        ;; Verify sender is the owner
        (asserts! (is-eq sender (get owner heritage-data)) ERR_NOT_HERITAGE_OWNER)
        (asserts! (is-eq tx-sender sender) ERR_NOT_AUTHORIZED)
        
        ;; Transfer NFT
        (try! (nft-transfer? heritage-nft heritage-id sender recipient))
        
        ;; Update heritage record owner
        (map-set heritage-records
            { heritage-id: heritage-id }
            (merge heritage-data { owner: recipient })
        )
        
        ;; Update owner counts
        (let 
            (
                (sender-count (default-to u0 (get heritage-count (map-get? heritage-owners { owner: sender }))))
                (recipient-count (default-to u0 (get heritage-count (map-get? heritage-owners { owner: recipient }))))
            )
            (map-set heritage-owners { owner: sender } { heritage-count: (- sender-count u1) })
            (map-set heritage-owners { owner: recipient } { heritage-count: (+ recipient-count u1) })
        )
        
        (ok true)
    )
)

;; Admin function to authorize validators
(define-public (authorize-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set authorized-validators
            { validator: validator }
            { authorized: true, reputation-score: u0 }
        )
        (ok true)
    )
)

;; Admin function to revoke validator authorization
(define-public (revoke-validator (validator principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set authorized-validators
            { validator: validator }
            { authorized: false, reputation-score: u0 }
        )
        (ok true)
    )
)

;; Update registration fee (admin only)
(define-public (set-registration-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set registration-fee new-fee)
        (ok true)
    )
)

;; Read-only Functions

;; Get heritage record details
(define-read-only (get-heritage-record (heritage-id uint))
    (map-get? heritage-records { heritage-id: heritage-id })
)

;; Get heritage owner
(define-read-only (get-heritage-owner (heritage-id uint))
    (match (map-get? heritage-records { heritage-id: heritage-id })
        record (some (get owner record))
        none
    )
)

;; Get owner heritage count
(define-read-only (get-owner-heritage-count (owner principal))
    (default-to u0 (get heritage-count (map-get? heritage-owners { owner: owner })))
)

;; Check if validator is authorized
(define-read-only (is-validator-authorized (validator principal))
    (match (map-get? authorized-validators { validator: validator })
        validator-info (get authorized validator-info)
        false
    )
)

;; Get validator reputation score
(define-read-only (get-validator-reputation (validator principal))
    (match (map-get? authorized-validators { validator: validator })
        validator-info (get reputation-score validator-info)
        u0
    )
)

;; Get verification history
(define-read-only (get-verification-history (heritage-id uint))
    (map-get? heritage-verification-history { heritage-id: heritage-id })
)

;; Get next heritage ID
(define-read-only (get-next-heritage-id)
    (var-get heritage-id-counter)
)

;; Get registration fee
(define-read-only (get-registration-fee)
    (var-get registration-fee)
)

;; Get contract balance
(define-read-only (get-contract-balance)
    (var-get contract-balance)
)

;; Get heritage ID by owner and index
(define-read-only (get-heritage-id-by-owner-index (owner principal) (index uint))
    (map-get? owner-to-heritage-ids { owner: owner, index: index })
)

;; NFT trait implementation
(define-read-only (get-owner (heritage-id uint))
    (ok (nft-get-owner? heritage-nft heritage-id))
)

(define-read-only (get-last-token-id)
    (ok (- (var-get heritage-id-counter) u1))
)

(define-read-only (get-token-uri (heritage-id uint))
    (match (map-get? heritage-records { heritage-id: heritage-id })
        record (ok (some (get metadata-uri record)))
        (ok none)
    )
)

;; title: heritage-registry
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

