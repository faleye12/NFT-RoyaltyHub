;; Digital Art NFT Rights Management Smart Contract
;; This contract manages intellectual property rights and usage licensing for digital art collections

;; Error constants for validation and access control
(define-constant ERR-CALLER-UNAUTHORIZED (err u100))
(define-constant ERR-ARTWORK-NOT-FOUND (err u101))
(define-constant ERR-RIGHTS-AGREEMENT-NOT-FOUND (err u102))
(define-constant ERR-AGREEMENT-TERM-EXPIRED (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-ARTWORK-ALREADY-REGISTERED (err u106))
(define-constant ERR-AGREEMENT-ALREADY-EXISTS (err u107))
(define-constant ERR-CREATOR-NOT-VERIFIED (err u108))
(define-constant ERR-INVALID-TIER-LEVEL (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-INVALID-COMMISSION-RATE (err u111))
(define-constant ERR-VERIFICATION-FAILED (err u112))
(define-constant ERR-INVALID-ADDRESS (err u113))

;; Contract administrator
(define-constant ADMIN tx-sender)

;; Artwork tier constants (rarity levels)
(define-constant TIER-COMMON u1)
(define-constant TIER-RARE u2)
(define-constant TIER-EPIC u3)
(define-constant TIER-LEGENDARY u4)

;; Rights agreement status constants
(define-constant AGREEMENT-STATUS-ACTIVE u1)
(define-constant AGREEMENT-STATUS-SUSPENDED u2)
(define-constant AGREEMENT-STATUS-TERMINATED u3)
(define-constant AGREEMENT-STATUS-ENDED u4)

;; Verification status constants
(define-constant VERIFICATION-PENDING u0)
(define-constant VERIFICATION-APPROVED u1)
(define-constant VERIFICATION-DENIED u2)

;; Input validation constants
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-METADATA-LENGTH u500)
(define-constant MAX-TERMS-LENGTH u300)
(define-constant MAX-USAGE-TERMS-LENGTH u200)
(define-constant MAX-CURATOR-NAME-LENGTH u100)
(define-constant MAX-COMMISSION-RATE u10000)
(define-constant MIN-AGREEMENT-PERIOD u1)
(define-constant MAX-AGREEMENT-PERIOD u525600)
(define-constant MAX-VERIFICATION-PERIOD u1051200)

;; Zero address constant
(define-constant ZERO-ADDRESS 'SP000000000000000000002Q6VF78)

;; Data structure for digital artworks
(define-map artworks
  { artwork-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    metadata-uri: (string-ascii 500),
    content-hash: (buff 32),
    tier: uint,
    verification-status: uint,
    registration-block: uint,
    base-royalty-fee: uint,
    commission-rate: uint,
    is-listed: bool,
    total-agreements: uint
  }
)

;; Data structure for rights agreements with detailed terms
(define-map rights-agreements
  { agreement-id: uint }
  {
    artwork-id: uint,
    licensee: principal,
    licensor: principal,
    start-date: uint,
    end-date: uint,
    agreement-fee: uint,
    commission-rate: uint,
    usage-terms: (string-ascii 200),
    status: uint,
    verified: bool,
    last-verification-date: uint
  }
)

;; Mapping for creator verification
(define-map creator-verifications
  { artwork-id: uint, verifier: principal }
  {
    verification-date: uint,
    verification-status: uint,
    verification-notes: (string-ascii 300),
    validity-end-date: uint
  }
)

;; Mapping for royalty payments and commissions
(define-map royalty-transactions
  { agreement-id: uint, transaction-id: uint }
  {
    amount: uint,
    transaction-date: uint,
    transaction-type: (string-ascii 20),
    is-verified: bool
  }
)

;; Mapping for authorized gallery curators
(define-map gallery-curators
  { curator: principal }
  { is-verified: bool, curator-name: (string-ascii 100) }
)

;; Data variables for state management
(define-data-var next-artwork-id uint u1)
(define-data-var next-agreement-id uint u1)
(define-data-var next-transaction-id uint u1)
(define-data-var system-paused bool false)
(define-data-var min-verification-interval uint u144)

;; Input validation helper functions
(define-private (validate-string-input (str (string-ascii 500)) (max-len uint))
  (and (> (len str) u0) (<= (len str) max-len))
)

(define-private (validate-principal-input (principal-addr principal))
  (not (is-eq principal-addr ZERO-ADDRESS))
)

(define-private (validate-curator-name (name (string-ascii 100)))
  (validate-string-input name MAX-CURATOR-NAME-LENGTH)
)

(define-private (validate-artwork-title (title (string-ascii 100)))
  (validate-string-input title MAX-TITLE-LENGTH)
)

(define-private (validate-metadata-uri (uri (string-ascii 500)))
  (validate-string-input uri MAX-METADATA-LENGTH)
)

(define-private (validate-terms-notes (notes (string-ascii 300)))
  (validate-string-input notes MAX-TERMS-LENGTH)
)

(define-private (validate-usage-terms (terms (string-ascii 200)))
  (validate-string-input terms MAX-USAGE-TERMS-LENGTH)
)

(define-private (validate-tier (tier uint))
  (and (>= tier TIER-COMMON) (<= tier TIER-LEGENDARY))
)

(define-private (validate-commission-rate (rate uint))
  (<= rate MAX-COMMISSION-RATE)
)

(define-private (validate-agreement-period (period uint))
  (and (>= period MIN-AGREEMENT-PERIOD) (<= period MAX-AGREEMENT-PERIOD))
)

(define-private (validate-verification-period (period uint))
  (and (> period u0) (<= period MAX-VERIFICATION-PERIOD))
)

(define-private (validate-artwork-id (id uint))
  (and (> id u0) (< id (var-get next-artwork-id)))
)

(define-private (validate-agreement-id (id uint))
  (and (> id u0) (< id (var-get next-agreement-id)))
)

(define-private (validate-agreement-status (status uint))
  (or 
    (is-eq status AGREEMENT-STATUS-ACTIVE)
    (is-eq status AGREEMENT-STATUS-SUSPENDED)
    (is-eq status AGREEMENT-STATUS-TERMINATED)
  )
)

;; Administrative function to pause/unpause system
(define-public (toggle-system-pause (should-pause bool))
  (begin
    (asserts! (is-eq tx-sender ADMIN) ERR-CALLER-UNAUTHORIZED)
    (var-set system-paused should-pause)
    (ok true)
  )
)

;; Function to authorize gallery curators
(define-public (add-gallery-curator (curator principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender ADMIN) ERR-CALLER-UNAUTHORIZED)
    (asserts! (validate-principal-input curator) ERR-INVALID-ADDRESS)
    (asserts! (validate-curator-name name) ERR-INVALID-INPUT)
    (map-set gallery-curators
      { curator: curator }
      { is-verified: true, curator-name: name }
    )
    (ok true)
  )
)

;; Function to register a digital artwork
(define-public (register-artwork 
  (title (string-ascii 100))
  (metadata-uri (string-ascii 500))
  (content-hash (buff 32))
  (tier uint)
  (base-royalty-fee uint)
  (commission-rate uint))
  (let
    (
      (artwork-id (var-get next-artwork-id))
    )
    (asserts! (not (var-get system-paused)) ERR-CALLER-UNAUTHORIZED)
    (asserts! (validate-artwork-title title) ERR-INVALID-INPUT)
    (asserts! (validate-metadata-uri metadata-uri) ERR-INVALID-INPUT)
    (asserts! (> (len content-hash) u0) ERR-INVALID-INPUT)
    (asserts! (validate-tier tier) ERR-INVALID-TIER-LEVEL)
    (asserts! (validate-commission-rate commission-rate) ERR-INVALID-COMMISSION-RATE)
    (asserts! (> base-royalty-fee u0) ERR-INVALID-INPUT)
    
    (map-set artworks
      { artwork-id: artwork-id }
      {
        creator: tx-sender,
        title: title,
        metadata-uri: metadata-uri,
        content-hash: content-hash,
        tier: tier,
        verification-status: VERIFICATION-PENDING,
        registration-block: block-height,
        base-royalty-fee: base-royalty-fee,
        commission-rate: commission-rate,
        is-listed: true,
        total-agreements: u0
      }
    )
    
    (var-set next-artwork-id (+ artwork-id u1))
    (ok artwork-id)
  )
)

;; Function for curators to verify artworks
(define-public (verify-artwork 
  (artwork-id uint)
  (verification-notes (string-ascii 300))
  (validity-duration uint))
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND))
      (curator-info (unwrap! (map-get? gallery-curators { curator: tx-sender }) ERR-CALLER-UNAUTHORIZED))
    )
    (asserts! (get is-verified curator-info) ERR-CALLER-UNAUTHORIZED)
    (asserts! (validate-artwork-id artwork-id) ERR-INVALID-INPUT)
    (asserts! (validate-terms-notes verification-notes) ERR-INVALID-INPUT)
    (asserts! (validate-verification-period validity-duration) ERR-INVALID-INPUT)
    
    (map-set creator-verifications
      { artwork-id: artwork-id, verifier: tx-sender }
      {
        verification-date: block-height,
        verification-status: VERIFICATION-APPROVED,
        verification-notes: verification-notes,
        validity-end-date: (+ block-height validity-duration)
      }
    )
    
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { verification-status: VERIFICATION-APPROVED })
    )
    
    (ok true)
  )
)

;; Function to request a rights agreement for an artwork
(define-public (request-rights-agreement 
  (artwork-id uint)
  (agreement-duration-blocks uint)
  (usage-terms (string-ascii 200))
  (payment-amount uint))
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND))
      (agreement-id (var-get next-agreement-id))
      (required-fee (get base-royalty-fee artwork))
    )
    (asserts! (not (var-get system-paused)) ERR-CALLER-UNAUTHORIZED)
    (asserts! (validate-artwork-id artwork-id) ERR-INVALID-INPUT)
    (asserts! (validate-agreement-period agreement-duration-blocks) ERR-INVALID-INPUT)
    (asserts! (validate-usage-terms usage-terms) ERR-INVALID-INPUT)
    (asserts! (> payment-amount u0) ERR-INVALID-INPUT)
    (asserts! (get is-listed artwork) ERR-ARTWORK-NOT-FOUND)
    (asserts! (is-eq (get verification-status artwork) VERIFICATION-APPROVED) ERR-CREATOR-NOT-VERIFIED)
    (asserts! (>= payment-amount required-fee) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer payment from licensee to artwork creator
    (try! (stx-transfer? payment-amount tx-sender (get creator artwork)))
    
    (map-set rights-agreements
      { agreement-id: agreement-id }
      {
        artwork-id: artwork-id,
        licensee: tx-sender,
        licensor: (get creator artwork),
        start-date: block-height,
        end-date: (+ block-height agreement-duration-blocks),
        agreement-fee: payment-amount,
        commission-rate: (get commission-rate artwork),
        usage-terms: usage-terms,
        status: AGREEMENT-STATUS-ACTIVE,
        verified: false,
        last-verification-date: block-height
      }
    )
    
    ;; Record payment
    (map-set royalty-transactions
      { agreement-id: agreement-id, transaction-id: (var-get next-transaction-id) }
      {
        amount: payment-amount,
        transaction-date: block-height,
        transaction-type: "RIGHTS-FEE",
        is-verified: true
      }
    )
    
    ;; Update artwork statistics
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { total-agreements: (+ (get total-agreements artwork) u1) })
    )
    
    (var-set next-agreement-id (+ agreement-id u1))
    (var-set next-transaction-id (+ (var-get next-transaction-id) u1))
    
    (ok agreement-id)
  )
)

;; Function to pay commission on artwork sales
(define-public (pay-commission (agreement-id uint) (sales-volume uint))
  (let
    (
      (agreement (unwrap! (map-get? rights-agreements { agreement-id: agreement-id }) ERR-RIGHTS-AGREEMENT-NOT-FOUND))
      (commission-amount (/ (* sales-volume (get commission-rate agreement)) u10000))
      (transaction-id (var-get next-transaction-id))
    )
    (asserts! (validate-agreement-id agreement-id) ERR-INVALID-INPUT)
    (asserts! (> sales-volume u0) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get licensee agreement)) ERR-CALLER-UNAUTHORIZED)
    (asserts! (is-eq (get status agreement) AGREEMENT-STATUS-ACTIVE) ERR-AGREEMENT-TERM-EXPIRED)
    (asserts! (< block-height (get end-date agreement)) ERR-AGREEMENT-TERM-EXPIRED)
    (asserts! (> commission-amount u0) ERR-INVALID-INPUT)
    
    ;; Transfer commission to licensor
    (try! (stx-transfer? commission-amount tx-sender (get licensor agreement)))
    
    ;; Record commission payment
    (map-set royalty-transactions
      { agreement-id: agreement-id, transaction-id: transaction-id }
      {
        amount: commission-amount,
        transaction-date: block-height,
        transaction-type: "COMMISSION",
        is-verified: true
      }
    )
    
    (var-set next-transaction-id (+ transaction-id u1))
    (ok commission-amount)
  )
)

;; Function to verify agreement compliance
(define-public (verify-agreement-compliance (agreement-id uint) (is-compliant bool))
  (let
    (
      (agreement (unwrap! (map-get? rights-agreements { agreement-id: agreement-id }) ERR-RIGHTS-AGREEMENT-NOT-FOUND))
      (curator-info (map-get? gallery-curators { curator: tx-sender }))
    )
    (asserts! (validate-agreement-id agreement-id) ERR-INVALID-INPUT)
    (asserts! 
      (or 
        (is-eq tx-sender (get licensor agreement))
        (and (is-some curator-info) (get is-verified (unwrap-panic curator-info)))
      ) 
      ERR-CALLER-UNAUTHORIZED
    )
    
    (map-set rights-agreements
      { agreement-id: agreement-id }
      (merge agreement { 
        verified: is-compliant,
        last-verification-date: block-height
      })
    )
    
    (ok true)
  )
)

;; Function to update agreement status
(define-public (modify-agreement-status (agreement-id uint) (new-status uint))
  (let
    (
      (agreement (unwrap! (map-get? rights-agreements { agreement-id: agreement-id }) ERR-RIGHTS-AGREEMENT-NOT-FOUND))
      (curator-info (map-get? gallery-curators { curator: tx-sender }))
    )
    (asserts! (validate-agreement-id agreement-id) ERR-INVALID-INPUT)
    (asserts! (validate-agreement-status new-status) ERR-INVALID-INPUT)
    (asserts! 
      (or 
        (is-eq tx-sender (get licensor agreement))
        (and (is-some curator-info) (get is-verified (unwrap-panic curator-info)))
      ) 
      ERR-CALLER-UNAUTHORIZED
    )
    
    (map-set rights-agreements
      { agreement-id: agreement-id }
      (merge agreement { status: new-status })
    )
    
    (ok true)
  )
)

;; Read-only function to retrieve artwork details
(define-read-only (fetch-artwork (artwork-id uint))
  (map-get? artworks { artwork-id: artwork-id })
)

;; Read-only function to retrieve rights agreement details
(define-read-only (fetch-agreement (agreement-id uint))
  (map-get? rights-agreements { agreement-id: agreement-id })
)

;; Read-only function to check if agreement is valid and active
(define-read-only (is-agreement-active (agreement-id uint))
  (match (map-get? rights-agreements { agreement-id: agreement-id })
    agreement (and 
      (is-eq (get status agreement) AGREEMENT-STATUS-ACTIVE)
      (< block-height (get end-date agreement))
    )
    false
  )
)

;; Read-only function to retrieve verification information
(define-read-only (fetch-verification-record (artwork-id uint) (verifier principal))
  (map-get? creator-verifications { artwork-id: artwork-id, verifier: verifier })
)

;; Read-only function to check if verification is up-to-date
(define-read-only (is-verification-current (agreement-id uint))
  (match (map-get? rights-agreements { agreement-id: agreement-id })
    agreement (< (- block-height (get last-verification-date agreement)) (var-get min-verification-interval))
    false
  )
)

;; Read-only function to calculate commission amount
(define-read-only (calculate-commission (agreement-id uint) (sales-volume uint))
  (match (map-get? rights-agreements { agreement-id: agreement-id })
    agreement (ok (/ (* sales-volume (get commission-rate agreement)) u10000))
    ERR-RIGHTS-AGREEMENT-NOT-FOUND
  )
)

;; Read-only function to retrieve transaction details
(define-read-only (fetch-transaction-record (agreement-id uint) (transaction-id uint))
  (map-get? royalty-transactions { agreement-id: agreement-id, transaction-id: transaction-id })
)

;; Read-only function to verify curator authorization
(define-read-only (is-curator-authorized (curator principal))
  (match (map-get? gallery-curators { curator: curator })
    curator-data (get is-verified curator-data)
    false
  )
)

;; Read-only function to get system status
(define-read-only (get-system-status)
  {
    is-paused: (var-get system-paused),
    next-artwork-id: (var-get next-artwork-id),
    next-agreement-id: (var-get next-agreement-id),
    admin: ADMIN
  }
)