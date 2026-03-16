;; title: CareChain Orphanage Funding Contract
;; version: 1.0.0
;; summary: Transparent blockchain orphanage funding with donor impact tracking
;; description: A comprehensive smart contract for managing orphanage donations,
;;              fund allocation, impact reporting, and donor transparency

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-ORPHANAGE-NOT-FOUND (err u1002))
(define-constant ERR-ALREADY-REGISTERED (err u1003))
(define-constant ERR-NOT-VERIFIED (err u1004))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1005))
(define-constant ERR-INVALID-AMOUNT (err u1006))
(define-constant ERR-ALLOCATION-NOT-FOUND (err u1007))
(define-constant ERR-ALREADY-REPORTED (err u1008))
(define-constant ERR-REPORT-NOT-FOUND (err u1009))
(define-constant ERR-INVALID-PARAMETERS (err u1010))

;; Contract owner/admin
(define-constant CONTRACT-OWNER tx-sender)

;; Minimum donation amount (in microSTX)
(define-constant MIN-DONATION-AMOUNT u1000000) ;; 1 STX

;; Maximum allocation percentage (basis points)
(define-constant MAX-ALLOCATION-PERCENTAGE u10000) ;; 100%

;; ============================================================================
;; DATA VARIABLES
;; ============================================================================

;; Counter for unique IDs
(define-data-var orphanage-counter uint u0)
(define-data-var donation-counter uint u0)
(define-data-var allocation-counter uint u0)
(define-data-var impact-report-counter uint u0)

;; Total platform statistics
(define-data-var total-donations uint u0)
(define-data-var total-verified-orphanages uint u0)
(define-data-var total-children-helped uint u0)

;; ============================================================================
;; DATA MAPS
;; ============================================================================

;; Orphanage registry
(define-map orphanages uint {
  name: (string-ascii 100),
  description: (string-ascii 500),
  location: (string-ascii 100),
  contact-info: (string-ascii 200),
  wallet-address: principal,
  is-verified: bool,
  registration-block: uint,
  total-received: uint,
  total-allocated: uint,
  children-count: uint,
  verification-date: (optional uint)
})

;; Donor information and history
(define-map donors principal {
  total-donated: uint,
  donation-count: uint,
  first-donation-block: uint,
  last-donation-block: uint
})

;; Individual donation records
(define-map donations uint {
  donor: principal,
  orphanage-id: uint,
  amount: uint,
  donation-block: uint,
  message: (optional (string-ascii 200)),
  is-allocated: bool
})

;; Fund allocation tracking
(define-map fund-allocations uint {
  orphanage-id: uint,
  donation-id: uint,
  amount: uint,
  purpose: (string-ascii 200),
  allocation-block: uint,
  is-used: bool,
  impact-reported: bool
})

;; Impact reports
(define-map impact-reports uint {
  allocation-id: uint,
  orphanage-id: uint,
  children-helped: uint,
  description: (string-ascii 500),
  evidence-hash: (string-ascii 64),
  report-block: uint,
  verified: bool
})

;; Orphanage verification requests
(define-map verification-requests principal {
  orphanage-id: uint,
  request-block: uint,
  documents-hash: (string-ascii 64),
  status: (string-ascii 20) ;; "pending", "approved", "rejected"
})

;; ============================================================================
;; PUBLIC FUNCTIONS
;; ============================================================================

;; Register a new orphanage
(define-public (register-orphanage 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (location (string-ascii 100))
  (contact-info (string-ascii 200))
  (children-count uint))
  (let (
    (orphanage-id (+ (var-get orphanage-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate input parameters
    (asserts! (and (> (len name) u0) (> (len description) u0) (> (len location) u0)) ERR-INVALID-PARAMETERS)
    
    ;; Create orphanage record
    (map-set orphanages orphanage-id {
      name: name,
      description: description,
      location: location,
      contact-info: contact-info,
      wallet-address: tx-sender,
      is-verified: false,
      registration-block: current-block,
      total-received: u0,
      total-allocated: u0,
      children-count: children-count,
      verification-date: none
    })
    
    ;; Update counter
    (var-set orphanage-counter orphanage-id)
    
    (ok orphanage-id)
  )
)

;; Verify an orphanage (admin only)
(define-public (verify-orphanage (orphanage-id uint) (approved bool))
  (let (
    (orphanage-data (unwrap! (map-get? orphanages orphanage-id) ERR-ORPHANAGE-NOT-FOUND))
    (current-block stacks-block-height)
  )
    ;; Only contract owner can verify
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Update orphanage verification status
    (map-set orphanages orphanage-id 
      (merge orphanage-data {
        is-verified: approved,
        verification-date: (some current-block)
      })
    )
    
    ;; Update total verified orphanages counter
    (if approved
      (var-set total-verified-orphanages (+ (var-get total-verified-orphanages) u1))
      true
    )
    
    (ok approved)
  )
)

;; Make a donation to an orphanage
(define-public (donate 
  (orphanage-id uint) 
  (amount uint) 
  (message (optional (string-ascii 200))))
  (let (
    (orphanage-data (unwrap! (map-get? orphanages orphanage-id) ERR-ORPHANAGE-NOT-FOUND))
    (donation-id (+ (var-get donation-counter) u1))
    (current-block stacks-block-height)
    (donor-data (default-to 
      { total-donated: u0, donation-count: u0, first-donation-block: current-block, last-donation-block: current-block }
      (map-get? donors tx-sender)
    ))
  )
    ;; Validate donation amount
    (asserts! (>= amount MIN-DONATION-AMOUNT) ERR-INVALID-AMOUNT)
    
    ;; Orphanage must be verified to receive donations
    (asserts! (get is-verified orphanage-data) ERR-NOT-VERIFIED)
    
    ;; Transfer STX to orphanage
    (try! (stx-transfer? amount tx-sender (get wallet-address orphanage-data)))
    
    ;; Record donation
    (map-set donations donation-id {
      donor: tx-sender,
      orphanage-id: orphanage-id,
      amount: amount,
      donation-block: current-block,
      message: message,
      is-allocated: false
    })
    
    ;; Update orphanage total received
    (map-set orphanages orphanage-id 
      (merge orphanage-data {
        total-received: (+ (get total-received orphanage-data) amount)
      })
    )
    
    ;; Update donor information
    (map-set donors tx-sender {
      total-donated: (+ (get total-donated donor-data) amount),
      donation-count: (+ (get donation-count donor-data) u1),
      first-donation-block: (get first-donation-block donor-data),
      last-donation-block: current-block
    })
    
    ;; Update counters
    (var-set donation-counter donation-id)
    (var-set total-donations (+ (var-get total-donations) amount))
    
    (ok donation-id)
  )
)

;; Allocate funds for specific purposes (orphanage only)
(define-public (allocate-funds 
  (donation-id uint) 
  (amount uint) 
  (purpose (string-ascii 200)))
  (let (
    (donation-data (unwrap! (map-get? donations donation-id) ERR-ALLOCATION-NOT-FOUND))
    (orphanage-data (unwrap! (map-get? orphanages (get orphanage-id donation-data)) ERR-ORPHANAGE-NOT-FOUND))
    (allocation-id (+ (var-get allocation-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Only the orphanage can allocate their received funds
    (asserts! (is-eq tx-sender (get wallet-address orphanage-data)) ERR-NOT-AUTHORIZED)
    
    ;; Validate allocation amount
    (asserts! (and (> amount u0) (<= amount (get amount donation-data))) ERR-INVALID-AMOUNT)
    
    ;; Validate purpose description
    (asserts! (> (len purpose) u0) ERR-INVALID-PARAMETERS)
    
    ;; Create allocation record
    (map-set fund-allocations allocation-id {
      orphanage-id: (get orphanage-id donation-data),
      donation-id: donation-id,
      amount: amount,
      purpose: purpose,
      allocation-block: current-block,
      is-used: true,
      impact-reported: false
    })
    
    ;; Update donation allocation status
    (map-set donations donation-id 
      (merge donation-data { is-allocated: true })
    )
    
    ;; Update orphanage total allocated
    (map-set orphanages (get orphanage-id donation-data)
      (merge orphanage-data {
        total-allocated: (+ (get total-allocated orphanage-data) amount)
      })
    )
    
    ;; Update counter
    (var-set allocation-counter allocation-id)
    
    (ok allocation-id)
  )
)

;; Report impact of fund usage (orphanage only)
(define-public (report-impact 
  (allocation-id uint) 
  (children-helped uint) 
  (description (string-ascii 500)) 
  (evidence-hash (string-ascii 64)))
  (let (
    (allocation-data (unwrap! (map-get? fund-allocations allocation-id) ERR-ALLOCATION-NOT-FOUND))
    (orphanage-data (unwrap! (map-get? orphanages (get orphanage-id allocation-data)) ERR-ORPHANAGE-NOT-FOUND))
    (report-id (+ (var-get impact-report-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Only the orphanage can report impact
    (asserts! (is-eq tx-sender (get wallet-address orphanage-data)) ERR-NOT-AUTHORIZED)
    
    ;; Check if impact already reported for this allocation
    (asserts! (not (get impact-reported allocation-data)) ERR-ALREADY-REPORTED)
    
    ;; Validate input parameters
    (asserts! (and (> children-helped u0) (> (len description) u0) (> (len evidence-hash) u0)) ERR-INVALID-PARAMETERS)
    
    ;; Create impact report
    (map-set impact-reports report-id {
      allocation-id: allocation-id,
      orphanage-id: (get orphanage-id allocation-data),
      children-helped: children-helped,
      description: description,
      evidence-hash: evidence-hash,
      report-block: current-block,
      verified: false
    })
    
    ;; Update allocation to mark impact as reported
    (map-set fund-allocations allocation-id 
      (merge allocation-data { impact-reported: true })
    )
    
    ;; Update total children helped
    (var-set total-children-helped (+ (var-get total-children-helped) children-helped))
    
    ;; Update counter
    (var-set impact-report-counter report-id)
    
    (ok report-id)
  )
)

;; Verify impact report (admin only)
(define-public (verify-impact (report-id uint) (verified bool))
  (let (
    (report-data (unwrap! (map-get? impact-reports report-id) ERR-REPORT-NOT-FOUND))
  )
    ;; Only contract owner can verify impact reports
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Update report verification status
    (map-set impact-reports report-id 
      (merge report-data { verified: verified })
    )
    
    (ok verified)
  )
)

;; ============================================================================
;; READ-ONLY FUNCTIONS
;; ============================================================================

;; Get orphanage information
(define-read-only (get-orphanage-info (orphanage-id uint))
  (map-get? orphanages orphanage-id)
)

;; Get donor history
(define-read-only (get-donor-history (donor principal))
  (map-get? donors donor)
)

;; Get donation details
(define-read-only (get-donation (donation-id uint))
  (map-get? donations donation-id)
)

;; Get fund allocation details
(define-read-only (get-fund-allocation (allocation-id uint))
  (map-get? fund-allocations allocation-id)
)

;; Get impact report
(define-read-only (get-impact-report (report-id uint))
  (map-get? impact-reports report-id)
)

;; Get total donations
(define-read-only (get-total-donations)
  (var-get total-donations)
)

;; Get total verified orphanages
(define-read-only (get-total-verified-orphanages)
  (var-get total-verified-orphanages)
)

;; Get total children helped
(define-read-only (get-total-children-helped)
  (var-get total-children-helped)
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-donations: (var-get total-donations),
    total-verified-orphanages: (var-get total-verified-orphanages),
    total-children-helped: (var-get total-children-helped),
    total-orphanages: (var-get orphanage-counter),
    total-donation-records: (var-get donation-counter)
  }
)

;; Check if orphanage is verified
(define-read-only (is-orphanage-verified (orphanage-id uint))
  (match (map-get? orphanages orphanage-id)
    orphanage-data (get is-verified orphanage-data)
    false
  )
)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Private function to validate string length
(define-private (is-valid-string (input (string-ascii 500)) (min-length uint) (max-length uint))
  (and (>= (len input) min-length) (<= (len input) max-length))
)

;; Private function to calculate percentage
(define-private (calculate-percentage (amount uint) (percentage uint))
  (/ (* amount percentage) MAX-ALLOCATION-PERCENTAGE)
)

;; ============================================================================
;; CONTRACT INITIALIZATION
;; ============================================================================

;; Contract initialization - sets initial values
(begin
  (var-set orphanage-counter u0)
  (var-set donation-counter u0)
  (var-set allocation-counter u0)
  (var-set impact-report-counter u0)
  (var-set total-donations u0)
  (var-set total-verified-orphanages u0)
  (var-set total-children-helped u0)
)
