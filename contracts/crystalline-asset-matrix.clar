;; crystalline-asset-matrix
;; Decentralized registry system for digital creative compositions and collaborative collections

;; ========================================================================
;; Administrative Configuration and System Error Declarations
;; ========================================================================
(define-constant PRIME-ARCHITECT tx-sender)
(define-constant ERR-COMPOSITION-MISSING (err u301))
(define-constant ERR-COMPOSITION-DUPLICATE (err u302))
(define-constant ERR-INVALID-PARAMETERS (err u303))
(define-constant ERR-BOUNDARY-VIOLATION (err u304))
(define-constant ERR-AUTHENTICATION-FAILURE (err u305))
(define-constant ERR-PERMISSION-DENIED (err u306))
(define-constant ERR-INSUFFICIENT-AUTHORITY (err u307))
(define-constant ERR-OPERATION-FORBIDDEN (err u308))

;; ========================================================================
;; System State Management Variables
;; ========================================================================
(define-data-var compilation-sequence-tracker uint u0)
(define-data-var composition-registry-counter uint u0)

;; ========================================================================
;; Comprehensive Data Architecture Specifications
;; ========================================================================

;; Primary composition metadata storage registry
(define-map composition-manifest
    {opus-identifier: uint}
    {
        opus-designation: (string-ascii 64),
        originator: (string-ascii 32),
        custodian: principal,
        temporal-span: uint,
        inception-altitude: uint,
        category-label: (string-ascii 32),
        descriptive-markers: (list 8 (string-ascii 24))
    }
)

;; Access authorization management system
(define-map access-credentials
    {opus-reference: uint, authorized-entity: principal}
    {authorization-status: bool}
)

;; Compilation collection registry for curated groupings
(define-map compilation-catalog
    {compilation-identifier: uint}
    {
        compilation-title: (string-ascii 64),
        compilation-synopsis: (string-ascii 256),
        collection-architect: principal,
        thematic-focus: (string-ascii 32),
        establishment-altitude: uint,
        modification-altitude: uint,
        included-works-tally: uint,
        public-contribution-enabled: bool
    }
)

;; Compilation membership tracking system
(define-map compilation-membership
    {compilation-reference: uint, member-entity: principal}
    {
        membership-active: bool,
        enrollment-altitude: uint,
        architect-designation: bool
    }
)

;; Compilation content association mapping
(define-map compilation-content-links
    {compilation-reference: uint, opus-reference: uint}
    {
        contributing-entity: principal,
        inclusion-altitude: uint
    }
)

;; Individual curation registry system
(define-map individual-curation-vault
    {vault-owner: principal, vault-sequence: uint}
    {
        vault-designation: (string-ascii 64),
        vault-narrative: (string-ascii 128),
        establishment-altitude: uint,
        revision-altitude: uint,
        contained-works-count: uint,
        visibility-configuration: bool
    }
)

;; Curation content association registry
(define-map curation-content-registry
    {curator-entity: principal, curation-sequence: uint, opus-reference: uint}
    {
        incorporation-altitude: uint,
        sequence-position: uint
    }
)

;; Individual curation sequence management
(define-map curator-sequence-management
    {curator-entity: principal}
    {subsequent-curation-sequence: uint}
)

;; Authorization transaction history ledger
(define-map authorization-chronicle
    {opus-reference: uint, authorization-grantor: principal, authorization-recipient: principal}
    {
        authorization-altitude: uint,
        revocation-altitude: uint,
        current-active-status: bool
    }
)

;; Composition evaluation system registry
(define-map composition-evaluations
    {opus-reference: uint, evaluator-entity: principal}
    {
        evaluation-score: uint,
        evaluation-commentary: (optional (string-ascii 256)),
        recent-modification-altitude: uint,
        initial-evaluation-altitude: uint
    }
)

;; Evaluation statistical aggregation system
(define-map evaluation-statistics
    {opus-reference: uint}
    {
        total-evaluations: uint,
        recent-evaluation-altitude: uint
    }
)

;; ========================================================================
;; Internal Utility Function Implementations
;; ========================================================================

;; Composition existence verification utility
(define-private (verify-composition-presence (opus-reference uint))
    (is-some (map-get? composition-manifest {opus-identifier: opus-reference}))
)

;; Composition temporal span retrieval function
(define-private (extract-composition-duration (opus-reference uint))
    (default-to u0 
        (get temporal-span 
            (map-get? composition-manifest {opus-identifier: opus-reference})
        )
    )
)

;; Descriptive marker format validation utility
(define-private (validate-marker-format (marker (string-ascii 24)))
    (and 
        (> (len marker) u0)
        (< (len marker) u25)
    )
)

;; Comprehensive marker collection validation function
(define-private (validate-marker-collection (markers (list 8 (string-ascii 24))))
    (and
        (> (len markers) u0)
        (<= (len markers) u8)
        (is-eq (len (filter validate-marker-format markers)) (len markers))
    )
)

;; Custodial authority verification function
(define-private (confirm-custodial-authority (opus-reference uint) (claimed-custodian principal))
    (match (map-get? composition-manifest {opus-identifier: opus-reference})
        composition-data (is-eq (get custodian composition-data) claimed-custodian)
        false
    )
)

;; Next available curation sequence retrieval utility
(define-private (retrieve-next-curation-sequence (curator-entity principal))
    (get subsequent-curation-sequence (default-to {subsequent-curation-sequence: u0} 
        (map-get? curator-sequence-management {curator-entity: curator-entity})))
)

;; ========================================================================
;; Primary System Operation Functions
;; ========================================================================

;; Individual curation vault incorporation function
(define-public (incorporate-into-individual-vault 
        (curation-sequence uint)
        (opus-reference uint)
    )
    (let
        ((vault-data (unwrap! (map-get? individual-curation-vault {vault-owner: tx-sender, vault-sequence: curation-sequence}) ERR-COMPOSITION-MISSING))
         (composition-data (unwrap! (map-get? composition-manifest {opus-identifier: opus-reference}) ERR-COMPOSITION-MISSING))
         (access-authorization (default-to {authorization-status: false} (map-get? access-credentials {opus-reference: opus-reference, authorized-entity: tx-sender}))))

        ;; Comprehensive verification procedures
        (asserts! (verify-composition-presence opus-reference) ERR-COMPOSITION-MISSING)
        (asserts! (or 
                    (is-eq (get custodian composition-data) tx-sender)
                    (get authorization-status access-authorization)
                  ) 
                ERR-PERMISSION-DENIED)

        ;; Duplication prevention mechanism
        (asserts! (is-none (map-get? curation-content-registry {curator-entity: tx-sender, curation-sequence: curation-sequence, opus-reference: opus-reference})) 
                 ERR-COMPOSITION-DUPLICATE)

        (ok true)
    )
)

;; Composition evaluation submission system
(define-public (submit-composition-evaluation 
        (opus-reference uint)
        (evaluation-score uint)
        (evaluation-commentary (optional (string-ascii 256)))
    )
    (let
        ((composition-data (unwrap! (map-get? composition-manifest {opus-identifier: opus-reference}) ERR-COMPOSITION-MISSING))
         (access-authorization (default-to {authorization-status: false} (map-get? access-credentials {opus-reference: opus-reference, authorized-entity: tx-sender})))
         (existing-evaluation (map-get? composition-evaluations {opus-reference: opus-reference, evaluator-entity: tx-sender})))

        ;; Comprehensive verification procedures
        (asserts! (verify-composition-presence opus-reference) ERR-COMPOSITION-MISSING)
        (asserts! (or 
                    (is-eq (get custodian composition-data) tx-sender)
                    (get authorization-status access-authorization)
                  ) 
                ERR-PERMISSION-DENIED)
        (asserts! (and (>= evaluation-score u1) (<= evaluation-score u5)) ERR-INVALID-PARAMETERS)

        ;; Commentary length validation when provided
        (if (is-some evaluation-commentary)
            (asserts! (and 
                        (> (len (default-to "" evaluation-commentary)) u0) 
                        (< (len (default-to "" evaluation-commentary)) u257)
                      ) 
                    ERR-INVALID-PARAMETERS)
            true
        )

        ;; Evaluation recording or modification
        (if (is-some existing-evaluation)
            ;; Existing evaluation modification
            (map-set composition-evaluations
                {opus-reference: opus-reference, evaluator-entity: tx-sender}
                {
                    evaluation-score: evaluation-score,
                    evaluation-commentary: evaluation-commentary,
                    recent-modification-altitude: block-height,
                    initial-evaluation-altitude: (get initial-evaluation-altitude (unwrap! existing-evaluation ERR-COMPOSITION-MISSING))
                }
            )
            ;; New evaluation establishment
            (map-insert composition-evaluations
                {opus-reference: opus-reference, evaluator-entity: tx-sender}
                {
                    evaluation-score: evaluation-score,
                    evaluation-commentary: evaluation-commentary,
                    recent-modification-altitude: block-height,
                    initial-evaluation-altitude: block-height
                }
            )
        )

        ;; Statistical metrics maintenance
        (match (map-get? evaluation-statistics {opus-reference: opus-reference})
            current-statistics (map-set evaluation-statistics
                {opus-reference: opus-reference}
                (merge current-statistics {
                    total-evaluations: (if (is-some existing-evaluation) 
                                      (get total-evaluations current-statistics) 
                                      (+ (get total-evaluations current-statistics) u1)),
                    recent-evaluation-altitude: block-height
                })
            )
            (map-insert evaluation-statistics
                {opus-reference: opus-reference}
                {
                    total-evaluations: u1,
                    recent-evaluation-altitude: block-height
                }
            )
        )

        (ok true)
    )
)

;; New composition registration system
(define-public (register-new-composition 
        (opus-designation (string-ascii 64))
        (originator (string-ascii 32))
        (temporal-span uint)
        (category-label (string-ascii 32))
        (descriptive-markers (list 8 (string-ascii 24)))
    )
    (let
        ((fresh-opus-identifier (+ (var-get composition-registry-counter) u1)))

        ;; Comprehensive input validation procedures
        (asserts! (and (> (len opus-designation) u0) (< (len opus-designation) u65)) ERR-INVALID-PARAMETERS)
        (asserts! (and (> (len originator) u0) (< (len originator) u33)) ERR-INVALID-PARAMETERS)
        (asserts! (and (> temporal-span u0) (< temporal-span u10000)) ERR-BOUNDARY-VIOLATION)
        (asserts! (and (> (len category-label) u0) (< (len category-label) u33)) ERR-INVALID-PARAMETERS)
        (asserts! (validate-marker-collection descriptive-markers) ERR-INVALID-PARAMETERS)

        ;; Composition manifest establishment
        (map-insert composition-manifest
            {opus-identifier: fresh-opus-identifier}
            {
                opus-designation: opus-designation,
                originator: originator,
                custodian: tx-sender,
                temporal-span: temporal-span,
                inception-altitude: block-height,
                category-label: category-label,
                descriptive-markers: descriptive-markers
            }
        )

        ;; Initial access credential establishment for originator
        (map-insert access-credentials
            {opus-reference: fresh-opus-identifier, authorized-entity: tx-sender}
            {authorization-status: true}
        )

        ;; Global sequence counter advancement and identifier return
        (var-set composition-registry-counter fresh-opus-identifier)
        (ok fresh-opus-identifier)
    )
)

;; Composition removal from system registry
(define-public (remove-composition-from-registry (opus-reference uint))
    (let
        ((composition-data (unwrap! (map-get? composition-manifest {opus-identifier: opus-reference}) ERR-COMPOSITION-MISSING)))

        ;; Authorization verification procedures
        (asserts! (verify-composition-presence opus-reference) ERR-COMPOSITION-MISSING)
        (asserts! (is-eq (get custodian composition-data) tx-sender) ERR-AUTHENTICATION-FAILURE)

        ;; Complete composition record elimination
        (map-delete composition-manifest {opus-identifier: opus-reference})
        (map-delete access-credentials {opus-reference: opus-reference, authorized-entity: tx-sender})
        (ok true)
    )
)

;; Custodial authority transfer mechanism
(define-public (transfer-custodial-authority (opus-reference uint) (new-custodian principal))
    (let
        ((composition-data (unwrap! (map-get? composition-manifest {opus-identifier: opus-reference}) ERR-COMPOSITION-MISSING)))

        ;; Authorization verification procedures
        (asserts! (verify-composition-presence opus-reference) ERR-COMPOSITION-MISSING)
        (asserts! (is-eq (get custodian composition-data) tx-sender) ERR-AUTHENTICATION-FAILURE)

        ;; Custodial record modification
        (map-set composition-manifest
            {opus-identifier: opus-reference}
            (merge composition-data {custodian: new-custodian})
        )
        (ok true)
    )
)

;; Composition metadata modification system
(define-public (modify-composition-metadata 
        (opus-reference uint) 
        (revised-designation (string-ascii 64)) 
        (revised-temporal-span uint) 
        (revised-category-label (string-ascii 32)) 
        (revised-descriptive-markers (list 8 (string-ascii 24)))
    )
    (let
        ((composition-data (unwrap! (map-get? composition-manifest {opus-identifier: opus-reference}) ERR-COMPOSITION-MISSING)))

        ;; Authorization verification procedures
        (asserts! (verify-composition-presence opus-reference) ERR-COMPOSITION-MISSING)
        (asserts! (is-eq (get custodian composition-data) tx-sender) ERR-AUTHENTICATION-FAILURE)
        (asserts! (and (> (len revised-designation) u0) (< (len revised-designation) u65)) ERR-INVALID-PARAMETERS)
        (asserts! (and (> revised-temporal-span u0) (< revised-temporal-span u10000)) ERR-BOUNDARY-VIOLATION)
        (asserts! (and (> (len revised-category-label) u0) (< (len revised-category-label) u33)) ERR-INVALID-PARAMETERS)
        (asserts! (validate-marker-collection revised-descriptive-markers) ERR-INVALID-PARAMETERS)

        ;; Composition metadata revision
        (map-set composition-manifest
            {opus-identifier: opus-reference}
            (merge composition-data {
                opus-designation: revised-designation,
                temporal-span: revised-temporal-span,
                category-label: revised-category-label,
                descriptive-markers: revised-descriptive-markers
            })
        )
        (ok true)
    )
)

;; Access authorization grant mechanism
(define-public (grant-composition-access-authorization 
        (opus-reference uint)
        (authorized-entity principal)
    )
    (let
        ((composition-data (unwrap! (map-get? composition-manifest {opus-identifier: opus-reference}) ERR-COMPOSITION-MISSING)))

        ;; Authorization verification procedures
        (asserts! (verify-composition-presence opus-reference) ERR-COMPOSITION-MISSING)
        (asserts! (is-eq (get custodian composition-data) tx-sender) ERR-AUTHENTICATION-FAILURE)
        (asserts! (not (is-eq tx-sender authorized-entity)) ERR-INVALID-PARAMETERS)

        ;; Existing authorization verification
        (asserts! (is-none (map-get? access-credentials {opus-reference: opus-reference, authorized-entity: authorized-entity})) 
                 ERR-COMPOSITION-DUPLICATE)

        ;; Authorization credential establishment
        (map-insert access-credentials
            {opus-reference: opus-reference, authorized-entity: authorized-entity}
            {authorization-status: true}
        )

        ;; Authorization chronicle recording
        (map-insert authorization-chronicle
            {opus-reference: opus-reference, authorization-grantor: tx-sender, authorization-recipient: authorized-entity}
            {
                authorization-altitude: block-height,
                revocation-altitude: u0,
                current-active-status: true
            }
        )

        (ok true)
    )
)

;; Access authorization revocation mechanism
(define-public (revoke-composition-access-authorization 
        (opus-reference uint)
        (authorized-entity principal)
    )
    (let
        ((composition-data (unwrap! (map-get? composition-manifest {opus-identifier: opus-reference}) ERR-COMPOSITION-MISSING))
         (authorization-data (unwrap! (map-get? authorization-chronicle {opus-reference: opus-reference, authorization-grantor: tx-sender, authorization-recipient: authorized-entity}) ERR-COMPOSITION-MISSING)))

        ;; Authorization verification procedures
        (asserts! (verify-composition-presence opus-reference) ERR-COMPOSITION-MISSING)
        (asserts! (is-eq (get custodian composition-data) tx-sender) ERR-AUTHENTICATION-FAILURE)
        (asserts! (get current-active-status authorization-data) ERR-PERMISSION-DENIED)

        (ok true)
    )
)

