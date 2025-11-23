;; Blockchain-based Land Registry and Property Ownership System
;; Manages property registration, ownership transfers, and land records

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-property-disputed (err u105))
(define-constant err-property-mortgaged (err u106))
(define-constant err-invalid-transfer (err u107))
(define-constant err-pending-transaction (err u108))
(define-constant err-not-verified (err u109))
(define-constant err-invalid-area (err u110))

;; Data Variables
(define-data-var property-counter uint u0)
(define-data-var transaction-counter uint u0)
(define-data-var dispute-counter uint u0)
(define-data-var mortgage-counter uint u0)

;; Property Status
;; 1 = Available
;; 2 = Sold
;; 3 = Under Transaction
;; 4 = Disputed
;; 5 = Mortgaged

;; Property Types
;; 1 = Residential
;; 2 = Commercial
;; 3 = Agricultural
;; 4 = Industrial
;; 5 = Mixed-Use

;; Property Registry
(define-map properties
    { property-id: uint }
    {
        title-deed: (string-ascii 100),
        owner: principal,
        property-type: uint,
        address: (string-ascii 200),
        area-sqm: uint,
        coordinates: (string-ascii 100),
        registration-date: uint,
        last-transfer-date: uint,
        market-value: uint,
        status: uint,
        verified: bool,
        tax-paid: bool,
        zone: (string-ascii 50)
    }
)

;; Property Documents - Store document hashes
(define-map property-documents
    { property-id: uint, doc-type: (string-ascii 50) }
    {
        document-hash: (string-ascii 64),
        uploaded-by: principal,
        upload-date: uint,
        verified: bool,
        verifier: (optional principal)
    }
)

;; Ownership History
(define-map ownership-history
    { property-id: uint, record-id: uint }
    {
        previous-owner: principal,
        new-owner: principal,
        transfer-date: uint,
        sale-price: uint,
        transfer-type: (string-ascii 50),
        witness: (optional principal)
    }
)

;; Track ownership record count per property
(define-map ownership-record-count
    { property-id: uint }
    { count: uint }
)

;; Property Transactions
(define-map transactions
    { transaction-id: uint }
    {
        property-id: uint,
        seller: principal,
        buyer: principal,
        agreed-price: uint,
        initiation-date: uint,
        completion-date: (optional uint),
        status: (string-ascii 50),
        escrow-amount: uint,
        completed: bool
    }
)

;; Disputes
(define-map disputes
    { dispute-id: uint }
    {
        property-id: uint,
        claimant: principal,
        respondent: principal,
        dispute-date: uint,
        reason: (string-ascii 500),
        status: (string-ascii 50),
        resolution-date: (optional uint),
        resolved: bool,
        ruling: (optional (string-ascii 500))
    }
)

;; Mortgages
(define-map mortgages
    { mortgage-id: uint }
    {
        property-id: uint,
        borrower: principal,
        lender: principal,
        loan-amount: uint,
        interest-rate: uint,
        start-date: uint,
        duration-months: uint,
        monthly-payment: uint,
        outstanding-balance: uint,
        is-active: bool
    }
)

;; Property Boundaries
(define-map boundaries
    { property-id: uint }
    {
        north-boundary: (string-ascii 100),
        south-boundary: (string-ascii 100),
        east-boundary: (string-ascii 100),
        west-boundary: (string-ascii 100),
        surveyed-date: uint,
        surveyor: principal
    }
)

;; Land Use Permissions
(define-map land-use-permits
    { property-id: uint, permit-type: (string-ascii 50) }
    {
        issued-by: principal,
        issue-date: uint,
        expiry-date: uint,
        conditions: (string-ascii 500),
        is-active: bool
    }
)

;; Property Valuations
(define-map valuations
    { property-id: uint, valuation-id: uint }
    {
        valuer: principal,
        valuation-date: uint,
        assessed-value: uint,
        method: (string-ascii 100),
        notes: (string-ascii 500)
    }
)

;; Track valuation count per property
(define-map valuation-count
    { property-id: uint }
    { count: uint }
)

;; Registered Users (Government officials, surveyors, valuers)
(define-map registered-users
    { user: principal }
    {
        name: (string-ascii 100),
        role: (string-ascii 50),
        license-number: (string-ascii 100),
        registration-date: uint,
        is-active: bool
    }
)

;; Property Tax Records
(define-map tax-records
    { property-id: uint, tax-year: uint }
    {
        tax-amount: uint,
        paid: bool,
        payment-date: (optional uint),
        paid-by: (optional principal)
    }
)

;; Co-ownership (for properties with multiple owners)
(define-map co-owners
    { property-id: uint, owner: principal }
    {
        ownership-percentage: uint,
        added-date: uint,
        added-by: principal
    }
)

;; Read-only functions

(define-read-only (get-property (property-id uint))
    (map-get? properties { property-id: property-id })
)

(define-read-only (get-property-owner (property-id uint))
    (match (get-property property-id)
        property-data (ok (get owner property-data))
        err-not-found
    )
)

(define-read-only (get-transaction (transaction-id uint))
    (map-get? transactions { transaction-id: transaction-id })
)

(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (get-mortgage (mortgage-id uint))
    (map-get? mortgages { mortgage-id: mortgage-id })
)

(define-read-only (get-boundaries (property-id uint))
    (map-get? boundaries { property-id: property-id })
)

(define-read-only (get-ownership-history (property-id uint) (record-id uint))
    (map-get? ownership-history { property-id: property-id, record-id: record-id })
)

(define-read-only (get-ownership-record-count (property-id uint))
    (default-to { count: u0 }
        (map-get? ownership-record-count { property-id: property-id }))
)

(define-read-only (get-document (property-id uint) (doc-type (string-ascii 50)))
    (map-get? property-documents { property-id: property-id, doc-type: doc-type })
)

(define-read-only (get-valuation (property-id uint) (valuation-id uint))
    (map-get? valuations { property-id: property-id, valuation-id: valuation-id })
)

(define-read-only (get-tax-record (property-id uint) (tax-year uint))
    (map-get? tax-records { property-id: property-id, tax-year: tax-year })
)

(define-read-only (is-property-available (property-id uint))
    (match (get-property property-id)
        property-data
            (ok (and
                (is-eq (get status property-data) u1)
                (not (has-active-dispute property-id))
                (get verified property-data)))
        err-not-found
    )
)

(define-read-only (has-active-dispute (property-id uint))
    (is-eq (get status (default-to 
        { status: u0, verified: false, owner: contract-owner, title-deed: "", 
          property-type: u0, address: "", area-sqm: u0, coordinates: "",
          registration-date: u0, last-transfer-date: u0, market-value: u0,
          tax-paid: false, zone: "" }
        (get-property property-id))) u4)
)

(define-read-only (is-user-registered (user principal))
    (match (map-get? registered-users { user: user })
        user-data (get is-active user-data)
        false
    )
)

(define-read-only (get-property-value (property-id uint))
    (match (get-property property-id)
        property-data (ok (get market-value property-data))
        err-not-found
    )
)

;; Private functions

(define-private (is-property-owner (property-id uint) (user principal))
    (match (get-property property-id)
        property-data (is-eq (get owner property-data) user)
        false
    )
)

;; Public functions

;; Register a new user (government official, surveyor, etc.)
(define-public (register-user
    (user principal)
    (name (string-ascii 100))
    (role (string-ascii 50))
    (license-number (string-ascii 100))
    (registration-date uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set registered-users
            { user: user }
            {
                name: name,
                role: role,
                license-number: license-number,
                registration-date: registration-date,
                is-active: true
            }
        )
        
        (ok true)
    )
)

;; Register a new property
(define-public (register-property
    (title-deed (string-ascii 100))
    (property-type uint)
    (address (string-ascii 200))
    (area-sqm uint)
    (coordinates (string-ascii 100))
    (registration-date uint)
    (market-value uint)
    (zone (string-ascii 50)))
    (let
        (
            (new-property-id (+ (var-get property-counter) u1))
        )
        (asserts! (> area-sqm u0) err-invalid-area)
        (asserts! (> market-value u0) err-invalid-price)
        
        (map-set properties
            { property-id: new-property-id }
            {
                title-deed: title-deed,
                owner: tx-sender,
                property-type: property-type,
                address: address,
                area-sqm: area-sqm,
                coordinates: coordinates,
                registration-date: registration-date,
                last-transfer-date: registration-date,
                market-value: market-value,
                status: u1,
                verified: false,
                tax-paid: true,
                zone: zone
            }
        )
        
        ;; Initialize ownership record count
        (map-set ownership-record-count
            { property-id: new-property-id }
            { count: u0 }
        )
        
        ;; Initialize valuation count
        (map-set valuation-count
            { property-id: new-property-id }
            { count: u0 }
        )
        
        (var-set property-counter new-property-id)
        (ok new-property-id)
    )
)

;; Verify property (by authorized official)
(define-public (verify-property (property-id uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender contract-owner)
            (is-user-registered tx-sender)) err-unauthorized)
        
        (map-set properties
            { property-id: property-id }
            (merge property-data { verified: true })
        )
        
        (ok true)
    )
)

;; Upload property document
(define-public (upload-document
    (property-id uint)
    (doc-type (string-ascii 50))
    (document-hash (string-ascii 64))
    (upload-date uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
        
        (map-set property-documents
            { property-id: property-id, doc-type: doc-type }
            {
                document-hash: document-hash,
                uploaded-by: tx-sender,
                upload-date: upload-date,
                verified: false,
                verifier: none
            }
        )
        
        (ok true)
    )
)

;; Verify document (by authorized official)
(define-public (verify-document (property-id uint) (doc-type (string-ascii 50)))
    (let
        (
            (doc-data (unwrap! (get-document property-id doc-type) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender contract-owner)
            (is-user-registered tx-sender)) err-unauthorized)
        
        (map-set property-documents
            { property-id: property-id, doc-type: doc-type }
            (merge doc-data { 
                verified: true,
                verifier: (some tx-sender)
            })
        )
        
        (ok true)
    )
)

;; Set property boundaries
(define-public (set-boundaries
    (property-id uint)
    (north (string-ascii 100))
    (south (string-ascii 100))
    (east (string-ascii 100))
    (west (string-ascii 100))
    (surveyed-date uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (or
            (is-property-owner property-id tx-sender)
            (is-user-registered tx-sender)) err-unauthorized)
        
        (map-set boundaries
            { property-id: property-id }
            {
                north-boundary: north,
                south-boundary: south,
                east-boundary: east,
                west-boundary: west,
                surveyed-date: surveyed-date,
                surveyor: tx-sender
            }
        )
        
        (ok true)
    )
)

;; Initiate property transaction
(define-public (initiate-transaction
    (property-id uint)
    (buyer principal)
    (agreed-price uint)
    (initiation-date uint)
    (escrow-amount uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
            (new-transaction-id (+ (var-get transaction-counter) u1))
        )
        (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status property-data) u1) err-pending-transaction)
        (asserts! (get verified property-data) err-not-verified)
        (asserts! (> agreed-price u0) err-invalid-price)
        
        (map-set transactions
            { transaction-id: new-transaction-id }
            {
                property-id: property-id,
                seller: tx-sender,
                buyer: buyer,
                agreed-price: agreed-price,
                initiation-date: initiation-date,
                completion-date: none,
                status: "pending",
                escrow-amount: escrow-amount,
                completed: false
            }
        )
        
        ;; Update property status to under transaction
        (map-set properties
            { property-id: property-id }
            (merge property-data { status: u3 })
        )
        
        (var-set transaction-counter new-transaction-id)
        (ok new-transaction-id)
    )
)

;; Complete property transfer
(define-public (complete-transfer
    (transaction-id uint)
    (completion-date uint))
    (let
        (
            (transaction-data (unwrap! (get-transaction transaction-id) err-not-found))
            (property-id (get property-id transaction-data))
            (property-data (unwrap! (get-property property-id) err-not-found))
            (current-count (get count (get-ownership-record-count property-id)))
            (new-record-id (+ current-count u1))
        )
        (asserts! (is-eq tx-sender (get buyer transaction-data)) err-unauthorized)
        (asserts! (not (get completed transaction-data)) err-invalid-transfer)
        
        ;; Record ownership history
        (map-set ownership-history
            { property-id: property-id, record-id: new-record-id }
            {
                previous-owner: (get owner property-data),
                new-owner: (get buyer transaction-data),
                transfer-date: completion-date,
                sale-price: (get agreed-price transaction-data),
                transfer-type: "sale",
                witness: none
            }
        )
        
        (map-set ownership-record-count
            { property-id: property-id }
            { count: new-record-id }
        )
        
        ;; Update property ownership
        (map-set properties
            { property-id: property-id }
            (merge property-data {
                owner: (get buyer transaction-data),
                last-transfer-date: completion-date,
                market-value: (get agreed-price transaction-data),
                status: u2
            })
        )
        
        ;; Complete transaction
        (map-set transactions
            { transaction-id: transaction-id }
            (merge transaction-data {
                completion-date: (some completion-date),
                status: "completed",
                completed: true
            })
        )
        
        (ok true)
    )
)

;; Cancel transaction
(define-public (cancel-transaction (transaction-id uint))
    (let
        (
            (transaction-data (unwrap! (get-transaction transaction-id) err-not-found))
            (property-id (get property-id transaction-data))
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get seller transaction-data))
            (is-eq tx-sender (get buyer transaction-data))) err-unauthorized)
        (asserts! (not (get completed transaction-data)) err-invalid-transfer)
        
        ;; Update transaction status
        (map-set transactions
            { transaction-id: transaction-id }
            (merge transaction-data { status: "cancelled" })
        )
        
        ;; Revert property status to available
        (map-set properties
            { property-id: property-id }
            (merge property-data { status: u1 })
        )
        
        (ok true)
    )
)

;; File a dispute
(define-public (file-dispute
    (property-id uint)
    (respondent principal)
    (dispute-date uint)
    (reason (string-ascii 500)))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
            (new-dispute-id (+ (var-get dispute-counter) u1))
        )
        (map-set disputes
            { dispute-id: new-dispute-id }
            {
                property-id: property-id,
                claimant: tx-sender,
                respondent: respondent,
                dispute-date: dispute-date,
                reason: reason,
                status: "pending",
                resolution-date: none,
                resolved: false,
                ruling: none
            }
        )
        
        ;; Update property status to disputed
        (map-set properties
            { property-id: property-id }
            (merge property-data { status: u4 })
        )
        
        (var-set dispute-counter new-dispute-id)
        (ok new-dispute-id)
    )
)

;; Resolve dispute (by authorized official)
(define-public (resolve-dispute
    (dispute-id uint)
    (resolution-date uint)
    (ruling (string-ascii 500))
    (winner principal))
    (let
        (
            (dispute-data (unwrap! (get-dispute dispute-id) err-not-found))
            (property-id (get property-id dispute-data))
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender contract-owner)
            (is-user-registered tx-sender)) err-owner-only)
        
        (map-set disputes
            { dispute-id: dispute-id }
            (merge dispute-data {
                resolution-date: (some resolution-date),
                status: "resolved",
                resolved: true,
                ruling: (some ruling)
            })
        )
        
        ;; Update property owner if ruling favors claimant
        (map-set properties
            { property-id: property-id }
            (merge property-data {
                owner: winner,
                status: u1
            })
        )
        
        (ok true)
    )
)

;; Create mortgage
(define-public (create-mortgage
    (property-id uint)
    (lender principal)
    (loan-amount uint)
    (interest-rate uint)
    (start-date uint)
    (duration-months uint)
    (monthly-payment uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
            (new-mortgage-id (+ (var-get mortgage-counter) u1))
        )
        (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status property-data) u1) err-property-disputed)
        (asserts! (> loan-amount u0) err-invalid-price)
        
        (map-set mortgages
            { mortgage-id: new-mortgage-id }
            {
                property-id: property-id,
                borrower: tx-sender,
                lender: lender,
                loan-amount: loan-amount,
                interest-rate: interest-rate,
                start-date: start-date,
                duration-months: duration-months,
                monthly-payment: monthly-payment,
                outstanding-balance: loan-amount,
                is-active: true
            }
        )
        
        ;; Update property status to mortgaged
        (map-set properties
            { property-id: property-id }
            (merge property-data { status: u5 })
        )
        
        (var-set mortgage-counter new-mortgage-id)
        (ok new-mortgage-id)
    )
)

;; Pay mortgage installment
(define-public (pay-mortgage (mortgage-id uint) (payment-amount uint))
    (let
        (
            (mortgage-data (unwrap! (get-mortgage mortgage-id) err-not-found))
            (new-balance (if (>= (get outstanding-balance mortgage-data) payment-amount)
                (- (get outstanding-balance mortgage-data) payment-amount)
                u0))
        )
        (asserts! (is-eq tx-sender (get borrower mortgage-data)) err-unauthorized)
        (asserts! (get is-active mortgage-data) err-invalid-transfer)
        
        (map-set mortgages
            { mortgage-id: mortgage-id }
            (merge mortgage-data { outstanding-balance: new-balance })
        )
        
        (ok new-balance)
    )
)

;; Close mortgage
(define-public (close-mortgage (mortgage-id uint))
    (let
        (
            (mortgage-data (unwrap! (get-mortgage mortgage-id) err-not-found))
            (property-id (get property-id mortgage-data))
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get borrower mortgage-data))
            (is-eq tx-sender (get lender mortgage-data))) err-unauthorized)
        (asserts! (is-eq (get outstanding-balance mortgage-data) u0) err-invalid-transfer)
        
        (map-set mortgages
            { mortgage-id: mortgage-id }
            (merge mortgage-data { is-active: false })
        )
        
        ;; Update property status back to sold
        (map-set properties
            { property-id: property-id }
            (merge property-data { status: u2 })
        )
        
        (ok true)
    )
)

;; Add property valuation
(define-public (add-valuation
    (property-id uint)
    (valuation-date uint)
    (assessed-value uint)
    (method (string-ascii 100))
    (notes (string-ascii 500)))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
            (current-count (get count (default-to { count: u0 }
                (map-get? valuation-count { property-id: property-id }))))
            (new-valuation-id (+ current-count u1))
        )
        (asserts! (is-user-registered tx-sender) err-unauthorized)
        
        (map-set valuations
            { property-id: property-id, valuation-id: new-valuation-id }
            {
                valuer: tx-sender,
                valuation-date: valuation-date,
                assessed-value: assessed-value,
                method: method,
                notes: notes
            }
        )
        
        (map-set valuation-count
            { property-id: property-id }
            { count: new-valuation-id }
        )
        
        ;; Update property market value
        (map-set properties
            { property-id: property-id }
            (merge property-data { market-value: assessed-value })
        )
        
        (ok new-valuation-id)
    )
)

;; Record tax payment
(define-public (pay-property-tax
    (property-id uint)
    (tax-year uint)
    (tax-amount uint)
    (payment-date uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
        
        (map-set tax-records
            { property-id: property-id, tax-year: tax-year }
            {
                tax-amount: tax-amount,
                paid: true,
                payment-date: (some payment-date),
                paid-by: (some tx-sender)
            }
        )
        
        ;; Update property tax status
        (map-set properties
            { property-id: property-id }
            (merge property-data { tax-paid: true })
        )
        
        (ok true)
    )
)

;; Issue land use permit
(define-public (issue-permit
    (property-id uint)
    (permit-type (string-ascii 50))
    (issue-date uint)
    (expiry-date uint)
    (conditions (string-ascii 500)))
    (begin
        (asserts! (or
            (is-eq tx-sender contract-owner)
            (is-user-registered tx-sender)) err-unauthorized)
        (asserts! (is-some (get-property property-id)) err-not-found)
        
        (map-set land-use-permits
            { property-id: property-id, permit-type: permit-type }
            {
                issued-by: tx-sender,
                issue-date: issue-date,
                expiry-date: expiry-date,
                conditions: conditions,
                is-active: true
            }
        )
        
        (ok true)
    )
)

;; Add co-owner
(define-public (add-co-owner
    (property-id uint)
    (co-owner principal)
    (ownership-percentage uint)
    (added-date uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (is-property-owner property-id tx-sender) err-unauthorized)
        (asserts! (<= ownership-percentage u100) err-invalid-transfer)
        
        (map-set co-owners
            { property-id: property-id, owner: co-owner }
            {
                ownership-percentage: ownership-percentage,
                added-date: added-date,
                added-by: tx-sender
            }
        )
        
        (ok true)
    )
)

;; Update property market value
(define-public (update-market-value (property-id uint) (new-value uint))
    (let
        (
            (property-data (unwrap! (get-property property-id) err-not-found))
        )
        (asserts! (or
            (is-property-owner property-id tx-sender)
            (is-user-registered tx-sender)) err-unauthorized)
        (asserts! (> new-value u0) err-invalid-price)
        
        (map-set properties
            { property-id: property-id }
            (merge property-data { market-value: new-value })
        )
        
        (ok true)
    )
)