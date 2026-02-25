;; AwardNFT - NFT-Based Academic Awards System
;; An immutable honors record system for academic achievements

;; Define the NFT
(define-non-fungible-token award-nft uint)

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-RECIPIENT (err u103))
(define-constant ERR-INVALID-AWARD-TYPE (err u104))
(define-constant ERR-TRANSFER-NOT-ALLOWED (err u105))
(define-constant ERR-NOT-INSTITUTION (err u106))
(define-constant ERR-ALREADY-AUTHORIZED (err u107))

;; Award Type Constants
(define-constant AWARD-TYPE-HONOR-ROLL u1)
(define-constant AWARD-TYPE-DEANS-LIST u2)
(define-constant AWARD-TYPE-SCHOLARSHIP u3)
(define-constant AWARD-TYPE-ACADEMIC-EXCELLENCE u4)
(define-constant AWARD-TYPE-RESEARCH-ACHIEVEMENT u5)
(define-constant AWARD-TYPE-GRADUATION-HONOR u6)
(define-constant AWARD-TYPE-PERFECT-ATTENDANCE u7)
(define-constant AWARD-TYPE-LEADERSHIP u8)
(define-constant AWARD-TYPE-COMMUNITY-SERVICE u9)
(define-constant AWARD-TYPE-SPECIAL-RECOGNITION u10)

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var total-awards uint u0)

;; Data Maps
;; Track authorized institutions that can mint awards
(define-map authorized-institutions principal bool)

;; Store complete award metadata
(define-map award-metadata
  uint
  {
    award-type: uint,
    recipient: principal,
    issuing-institution: principal,
    date-issued: uint,
    description: (string-ascii 256),
    is-revoked: bool
  }
)

;; Track awards by recipient for easy lookup
(define-map recipient-awards
  { recipient: principal, index: uint }
  uint
)

;; Count of awards per recipient
(define-map recipient-award-count principal uint)

;; Track institution statistics
(define-map institution-stats
  principal
  {
    total-issued: uint,
    date-registered: uint
  }
)

;; Award type names for reference
(define-map award-type-names uint (string-ascii 50))

;; Initialize award type names
(map-set award-type-names AWARD-TYPE-HONOR-ROLL "Honor Roll")
(map-set award-type-names AWARD-TYPE-DEANS-LIST "Dean's List")
(map-set award-type-names AWARD-TYPE-SCHOLARSHIP "Scholarship Recipient")
(map-set award-type-names AWARD-TYPE-ACADEMIC-EXCELLENCE "Academic Excellence")
(map-set award-type-names AWARD-TYPE-RESEARCH-ACHIEVEMENT "Research Achievement")
(map-set award-type-names AWARD-TYPE-GRADUATION-HONOR "Graduation Honor")
(map-set award-type-names AWARD-TYPE-PERFECT-ATTENDANCE "Perfect Attendance")
(map-set award-type-names AWARD-TYPE-LEADERSHIP "Leadership Award")
(map-set award-type-names AWARD-TYPE-COMMUNITY-SERVICE "Community Service")
(map-set award-type-names AWARD-TYPE-SPECIAL-RECOGNITION "Special Recognition")

;; Initialize contract owner as first authorized institution
(map-set authorized-institutions CONTRACT-OWNER true)
(map-set institution-stats CONTRACT-OWNER { total-issued: u0, date-registered: u0 })

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if institution is authorized
(define-private (is-authorized-institution-check (institution principal))
  (default-to false (map-get? authorized-institutions institution))
)

;; Validate award type
(define-private (is-valid-award-type (award-type uint))
  (and (>= award-type u1) (<= award-type u10))
)

;; Increment recipient award count
(define-private (increment-recipient-count (recipient principal))
  (let
    (
      (current-count (default-to u0 (map-get? recipient-award-count recipient)))
    )
    (map-set recipient-award-count recipient (+ current-count u1))
    (ok current-count)
  )
)

;; Increment institution issued count
(define-private (increment-institution-count (institution principal))
  (let
    (
      (stats (default-to { total-issued: u0, date-registered: u0 } 
                         (map-get? institution-stats institution)))
    )
    (ok (map-set institution-stats institution 
      (merge stats { total-issued: (+ (get total-issued stats) u1) })
    ))
  )
)

;; Public Functions

;; Add an authorized institution (only contract owner)
(define-public (add-institution (institution principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-authorized-institution-check institution)) ERR-ALREADY-AUTHORIZED)
    (map-set authorized-institutions institution true)
    (map-set institution-stats institution 
      { total-issued: u0, date-registered: stacks-block-height }
    )
    (ok true)
  )
)

;; Remove an authorized institution (only contract owner)
(define-public (remove-institution (institution principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-institution-check institution) ERR-NOT-FOUND)
    (asserts! (not (is-eq institution CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    (map-set authorized-institutions institution false)
    (ok true)
  )
)

;; Mint a new academic award NFT
(define-public (mint-award 
  (recipient principal) 
  (award-type uint) 
  (date-issued uint) 
  (description (string-ascii 256))
  )
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
      (recipient-count (unwrap! (increment-recipient-count recipient) ERR-NOT-FOUND))
    )
    ;; Validations
    (asserts! (is-authorized-institution-check tx-sender) ERR-NOT-INSTITUTION)
    (asserts! (not (is-eq recipient tx-sender)) ERR-INVALID-RECIPIENT)
    (asserts! (is-valid-award-type award-type) ERR-INVALID-AWARD-TYPE)
    
    ;; Mint the NFT
    (try! (nft-mint? award-nft token-id recipient))
    
    ;; Store award metadata
    (map-set award-metadata token-id
      {
        award-type: award-type,
        recipient: recipient,
        issuing-institution: tx-sender,
        date-issued: date-issued,
        description: description,
        is-revoked: false
      }
    )
    
    ;; Track award for recipient
    (map-set recipient-awards 
      { recipient: recipient, index: recipient-count }
      token-id
    )
    
    ;; Update counters and stats
    (var-set last-token-id token-id)
    (var-set total-awards (+ (var-get total-awards) u1))
    (unwrap! (increment-institution-count tx-sender) ERR-NOT-FOUND)
    
    (ok token-id)
  )
)

;; Prevent transfers - awards are non-transferable (soul-bound)
(define-public (transfer 
  (token-id uint) 
  (sender principal) 
  (recipient principal)
  )
  ERR-TRANSFER-NOT-ALLOWED
)

;; Revoke an award (only issuing institution)
(define-public (revoke-award (token-id uint))
  (let
    (
      (award-data (unwrap! (map-get? award-metadata token-id) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get issuing-institution award-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-revoked award-data)) ERR-ALREADY-EXISTS)
    
    (map-set award-metadata token-id
      (merge award-data { is-revoked: true })
    )
    (ok true)
  )
)

;; Reinstate a revoked award (only issuing institution)
(define-public (reinstate-award (token-id uint))
  (let
    (
      (award-data (unwrap! (map-get? award-metadata token-id) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get issuing-institution award-data)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-revoked award-data) ERR-NOT-FOUND)
    
    (map-set award-metadata token-id
      (merge award-data { is-revoked: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get owner of an award NFT
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? award-nft token-id))
)

;; Get the last minted token ID
(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

;; Get total number of awards issued
(define-read-only (get-total-awards)
  (ok (var-get total-awards))
)

;; Get complete award metadata
(define-read-only (get-award-metadata (token-id uint))
  (ok (map-get? award-metadata token-id))
)

;; Check if an institution is authorized
(define-read-only (is-authorized-institution (institution principal))
  (ok (is-authorized-institution-check institution))
)

;; Get award type name
(define-read-only (get-award-type-name (award-type uint))
  (ok (map-get? award-type-names award-type))
)

;; Get number of awards for a recipient
(define-read-only (get-recipient-award-count (recipient principal))
  (ok (default-to u0 (map-get? recipient-award-count recipient)))
)

;; Get specific award ID for a recipient by index
(define-read-only (get-recipient-award-by-index (recipient principal) (index uint))
  (ok (map-get? recipient-awards { recipient: recipient, index: index }))
)

;; Get institution statistics
(define-read-only (get-institution-stats (institution principal))
  (ok (map-get? institution-stats institution))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; Check if award is revoked
(define-read-only (is-award-revoked (token-id uint))
  (match (map-get? award-metadata token-id)
    award-data (ok (get is-revoked award-data))
    ERR-NOT-FOUND
  )
)

;; Get all award details including type name
(define-read-only (get-full-award-info (token-id uint))
  (match (map-get? award-metadata token-id)
    award-data
      (ok {
        token-id: token-id,
        award-type: (get award-type award-data),
        award-type-name: (default-to "Unknown" (map-get? award-type-names (get award-type award-data))),
        recipient: (get recipient award-data),
        issuing-institution: (get issuing-institution award-data),
        date-issued: (get date-issued award-data),
        description: (get description award-data),
        is-revoked: (get is-revoked award-data)
      })
    ERR-NOT-FOUND
  )
)

;; Verify if an award belongs to a specific recipient
(define-read-only (verify-award-ownership (token-id uint) (claimed-owner principal))
  (match (nft-get-owner? award-nft token-id)
    owner (ok (is-eq owner claimed-owner))
    (ok false)
  )
)

;; Get token URI (for potential future metadata hosting)
(define-read-only (get-token-uri (token-id uint))
  (ok (some "https://awards.example.com/metadata/{id}"))
)

;; title: award-nft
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

