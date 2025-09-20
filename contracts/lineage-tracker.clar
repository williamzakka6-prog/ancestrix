;; Lineage Tracker Contract - Family Tree Management System
;; Tracks family lineage relationships and connections between heritage records

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_LINEAGE_NOT_FOUND (err u201))
(define-constant ERR_LINEAGE_ALREADY_EXISTS (err u202))
(define-constant ERR_INVALID_RELATIONSHIP (err u203))
(define-constant ERR_SELF_REFERENCE (err u204))
(define-constant ERR_CIRCULAR_REFERENCE (err u205))
(define-constant ERR_HERITAGE_NOT_VERIFIED (err u206))
(define-constant ERR_INSUFFICIENT_PERMISSION (err u207))
(define-constant ERR_MAX_CHILDREN_EXCEEDED (err u208))
(define-constant ERR_INVALID_GENERATION (err u209))

;; Data Variables
(define-data-var lineage-id-counter uint u1)
(define-data-var max-children-per-parent uint u20)
(define-data-var verification-required bool true)

;; Data Maps
(define-map lineage-relationships
    { lineage-id: uint }
    {
        parent-heritage-id: uint,
        child-heritage-id: uint,
        relationship-type: (string-ascii 20),
        verified: bool,
        created-by: principal,
        creation-timestamp: uint,
        verification-timestamp: (optional uint),
        verifier: (optional principal)
    }
)

(define-map parent-children
    { parent-heritage-id: uint }
    { children-count: uint }
)

(define-map child-parents
    { child-heritage-id: uint }
    { parents-count: uint }
)

(define-map family-tree-members
    { heritage-id: uint }
    {
        generation-level: int,
        direct-descendants: uint,
        direct-ancestors: uint,
        family-tree-id: uint
    }
)

(define-map lineage-verifiers
    { verifier: principal }
    { authorized: bool, verifications-count: uint }
)

(define-map heritage-lineage-index
    { heritage-id: uint, index: uint }
    { lineage-id: uint }
)

(define-map family-tree-stats
    { family-tree-id: uint }
    {
        total-members: uint,
        generation-depth: uint,
        creation-timestamp: uint,
        last-update: uint
    }
)

;; Public Functions

;; Create a parent-child lineage relationship
(define-public (create-lineage
    (parent-heritage-id uint)
    (child-heritage-id uint)
    (relationship-type (string-ascii 20))
)
    (let 
        (
            (lineage-id (var-get lineage-id-counter))
            (caller tx-sender)
            (current-time stacks-block-height)
            (parent-children-count (default-to u0 (get children-count (map-get? parent-children { parent-heritage-id: parent-heritage-id }))))
            (child-parents-count (default-to u0 (get parents-count (map-get? child-parents { child-heritage-id: child-heritage-id }))))
        )
        ;; Validate relationship parameters
        (asserts! (not (is-eq parent-heritage-id child-heritage-id)) ERR_SELF_REFERENCE)
        (asserts! (> (len relationship-type) u0) ERR_INVALID_RELATIONSHIP)
        (asserts! (< parent-children-count (var-get max-children-per-parent)) ERR_MAX_CHILDREN_EXCEEDED)
        
        ;; Check for circular references (simplified check)
        (asserts! (not (is-descendant parent-heritage-id child-heritage-id)) ERR_CIRCULAR_REFERENCE)
        
        ;; Check if relationship already exists
        (asserts! (is-none (get-existing-lineage parent-heritage-id child-heritage-id)) ERR_LINEAGE_ALREADY_EXISTS)
        
        ;; Create lineage relationship
        (map-set lineage-relationships
            { lineage-id: lineage-id }
            {
                parent-heritage-id: parent-heritage-id,
                child-heritage-id: child-heritage-id,
                relationship-type: relationship-type,
                verified: (not (var-get verification-required)),
                created-by: caller,
                creation-timestamp: current-time,
                verification-timestamp: none,
                verifier: none
            }
        )
        
        ;; Update parent-children count
        (map-set parent-children
            { parent-heritage-id: parent-heritage-id }
            { children-count: (+ parent-children-count u1) }
        )
        
        ;; Update child-parents count
        (map-set child-parents
            { child-heritage-id: child-heritage-id }
            { parents-count: (+ child-parents-count u1) }
        )
        
        ;; Update heritage lineage index for both parent and child
        (update-heritage-lineage-index parent-heritage-id lineage-id)
        (update-heritage-lineage-index child-heritage-id lineage-id)
        
        ;; Update family tree structure
        (update-family-tree-structure parent-heritage-id child-heritage-id)
        
        ;; Increment counter
        (var-set lineage-id-counter (+ lineage-id u1))
        
        (ok lineage-id)
    )
)

;; Verify a lineage relationship (authorized verifiers only)
(define-public (verify-lineage (lineage-id uint))
    (let 
        (
            (lineage-data (unwrap! (map-get? lineage-relationships { lineage-id: lineage-id }) ERR_LINEAGE_NOT_FOUND))
            (verifier tx-sender)
            (current-time stacks-block-height)
            (verifier-info (map-get? lineage-verifiers { verifier: verifier }))
        )
        ;; Check if verifier is authorized
        (asserts! (and (is-some verifier-info) 
                      (get authorized (unwrap-panic verifier-info))) 
                  ERR_NOT_AUTHORIZED)
        
        ;; Update lineage as verified
        (map-set lineage-relationships
            { lineage-id: lineage-id }
            (merge lineage-data {
                verified: true,
                verification-timestamp: (some current-time),
                verifier: (some verifier)
            })
        )
        
        ;; Update verifier statistics
        (map-set lineage-verifiers
            { verifier: verifier }
            (merge (unwrap-panic verifier-info) {
                verifications-count: (+ (get verifications-count (unwrap-panic verifier-info)) u1)
            })
        )
        
        (ok true)
    )
)

;; Remove a lineage relationship (creator or admin only)
(define-public (remove-lineage (lineage-id uint))
    (let 
        (
            (lineage-data (unwrap! (map-get? lineage-relationships { lineage-id: lineage-id }) ERR_LINEAGE_NOT_FOUND))
            (caller tx-sender)
        )
        ;; Check permissions (creator or contract owner)
        (asserts! (or (is-eq caller (get created-by lineage-data))
                     (is-eq caller CONTRACT_OWNER))
                  ERR_INSUFFICIENT_PERMISSION)
        
        ;; Update parent-children count
        (let ((parent-id (get parent-heritage-id lineage-data)))
            (match (map-get? parent-children { parent-heritage-id: parent-id })
                parent-info 
                (map-set parent-children
                    { parent-heritage-id: parent-id }
                    { children-count: (- (get children-count parent-info) u1) }
                )
                true
            )
        )
        
        ;; Update child-parents count
        (let ((child-id (get child-heritage-id lineage-data)))
            (match (map-get? child-parents { child-heritage-id: child-id })
                child-info
                (map-set child-parents
                    { child-heritage-id: child-id }
                    { parents-count: (- (get parents-count child-info) u1) }
                )
                true
            )
        )
        
        ;; Remove lineage relationship
        (map-delete lineage-relationships { lineage-id: lineage-id })
        
        (ok true)
    )
)

;; Admin function to authorize lineage verifiers
(define-public (authorize-lineage-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set lineage-verifiers
            { verifier: verifier }
            { authorized: true, verifications-count: u0 }
        )
        (ok true)
    )
)

;; Admin function to set verification requirement
(define-public (set-verification-required (required bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set verification-required required)
        (ok true)
    )
)

;; Admin function to set max children per parent
(define-public (set-max-children-per-parent (max-children uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (var-set max-children-per-parent max-children)
        (ok true)
    )
)

;; Read-only Functions

;; Get lineage relationship details
(define-read-only (get-lineage-relationship (lineage-id uint))
    (map-get? lineage-relationships { lineage-id: lineage-id })
)

;; Get children count for a parent heritage
(define-read-only (get-children-count (parent-heritage-id uint))
    (default-to u0 (get children-count (map-get? parent-children { parent-heritage-id: parent-heritage-id })))
)

;; Get parents count for a child heritage
(define-read-only (get-parents-count (child-heritage-id uint))
    (default-to u0 (get parents-count (map-get? child-parents { child-heritage-id: child-heritage-id })))
)

;; Check if verifier is authorized
(define-read-only (is-lineage-verifier-authorized (verifier principal))
    (match (map-get? lineage-verifiers { verifier: verifier })
        verifier-info (get authorized verifier-info)
        false
    )
)

;; Get verifier statistics
(define-read-only (get-verifier-stats (verifier principal))
    (map-get? lineage-verifiers { verifier: verifier })
)

;; Get family tree member info
(define-read-only (get-family-tree-member (heritage-id uint))
    (map-get? family-tree-members { heritage-id: heritage-id })
)

;; Get next lineage ID
(define-read-only (get-next-lineage-id)
    (var-get lineage-id-counter)
)

;; Get verification requirement setting
(define-read-only (is-verification-required)
    (var-get verification-required)
)

;; Get max children per parent setting
(define-read-only (get-max-children-per-parent)
    (var-get max-children-per-parent)
)

;; Check if heritage A is descendant of heritage B
(define-read-only (is-descendant (ancestor-id uint) (potential-descendant-id uint))
    ;; Simplified implementation - in a real system this would do recursive checking
    (is-some (get-existing-lineage ancestor-id potential-descendant-id))
)

;; Get existing lineage between two heritages
(define-read-only (get-existing-lineage (parent-id uint) (child-id uint))
    ;; This would need to iterate through lineage relationships
    ;; For now, returning none as placeholder
    none
)

;; Private Functions

;; Update heritage lineage index
(define-private (update-heritage-lineage-index (heritage-id uint) (lineage-id uint))
    (let ((current-count (get-heritage-lineage-count heritage-id)))
        (map-set heritage-lineage-index
            { heritage-id: heritage-id, index: current-count }
            { lineage-id: lineage-id }
        )
        true
    )
)

;; Get heritage lineage count (helper function)
(define-private (get-heritage-lineage-count (heritage-id uint))
    ;; Simplified - would count actual relationships in real implementation
    u0
)

;; Update family tree structure
(define-private (update-family-tree-structure (parent-id uint) (child-id uint))
    (let 
        (
            (current-time stacks-block-height)
            (parent-info (map-get? family-tree-members { heritage-id: parent-id }))
            (child-info (map-get? family-tree-members { heritage-id: child-id }))
        )
        ;; Update or create parent entry
        (match parent-info
            existing-parent
            (map-set family-tree-members
                { heritage-id: parent-id }
                (merge existing-parent {
                    direct-descendants: (+ (get direct-descendants existing-parent) u1)
                })
            )
            (map-set family-tree-members
                { heritage-id: parent-id }
                {
                    generation-level: 0,
                    direct-descendants: u1,
                    direct-ancestors: u0,
                    family-tree-id: parent-id
                }
            )
        )
        
        ;; Update or create child entry
        (match child-info
            existing-child
            (map-set family-tree-members
                { heritage-id: child-id }
                (merge existing-child {
                    direct-ancestors: (+ (get direct-ancestors existing-child) u1)
                })
            )
            (map-set family-tree-members
                { heritage-id: child-id }
                {
                    generation-level: -1,
                    direct-descendants: u0,
                    direct-ancestors: u1,
                    family-tree-id: parent-id
                }
            )
        )
        
        true
    )
)

