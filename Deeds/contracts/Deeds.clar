;; Define the Virtual Property NFT
(define-non-fungible-token property-id uint)

;; Define the property listings map
(define-map property-listings
  {property-id: uint}
  {landowner: principal, land-price: uint, listed-on: uint})

;; Define the developer fees map
(define-map developer-fees
  {property-id: uint}
  {original-developer: principal, fee-percentage: uint})

;; Define the metaverse administrator
(define-data-var metaverse-admin principal tx-sender)

;; Define metaverse state (for server maintenance)
(define-data-var metaverse-down bool false)

;; Define constants
(define-constant LAND_MIN_VALUE u1)
(define-constant LAND_MAX_VALUE u1000000000) ;; 1 billion microSTX
(define-constant MAX_DEVELOPER_FEE u15) ;; 15%
(define-constant PRICE_ADJUSTMENT_DELAY u86400) ;; 24 hours in seconds
(define-constant METAVERSE_CREATOR tx-sender)
(define-constant MAX_PROPERTY_NUMBER u1000000) ;; Maximum allowed property ID

;; Error codes
(define-constant ERR_PROPERTY_NOT_FOR_SALE (err u101))
(define-constant ERR_INSUFFICIENT_FUNDS (err u102))
(define-constant ERR_TRANSFER_UNSUCCESSFUL (err u103))
(define-constant ERR_INVALID_DEVELOPER_FEE (err u104))
(define-constant ERR_ACCESS_RESTRICTED (err u105))
(define-constant ERR_SELF_PURCHASE_BLOCKED (err u106))
(define-constant ERR_INVALID_LAND_PRICE (err u107))
(define-constant ERR_PRICE_ADJUSTMENT_RESTRICTED (err u108))
(define-constant ERR_METAVERSE_MAINTENANCE (err u109))
(define-constant ERR_PROPERTY_ALREADY_LISTED (err u110))
(define-constant ERR_INVALID_PROPERTY_NUMBER (err u111))
(define-constant ERR_INVALID_ADMIN (err u112))

;; Helper function to validate property ID
(define-private (validate-property-number (prop-id uint))
  (and 
    (>= prop-id u0)
    (<= prop-id MAX_PROPERTY_NUMBER)))

;; Helper function to validate admin
(define-private (validate-admin-change (new-admin principal))
  (and 
    (not (is-eq new-admin METAVERSE_CREATOR))
    (not (is-eq new-admin (var-get metaverse-admin)))))

;; Administrative Functions

(define-public (set-metaverse-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender METAVERSE_CREATOR) ERR_ACCESS_RESTRICTED)
    (asserts! (validate-admin-change new-admin) ERR_INVALID_ADMIN)
    (var-set metaverse-admin new-admin)
    (print {event: "metaverse-admin-changed", new-admin: new-admin})
    (ok true)))

(define-public (toggle-metaverse-status)
  (begin
    (asserts! (is-eq tx-sender (var-get metaverse-admin)) ERR_ACCESS_RESTRICTED)
    (ok (var-set metaverse-down (not (var-get metaverse-down))))))

;; Helper Functions

(define-read-only (is-property-listed (prop-id uint))
  (is-some (map-get? property-listings {property-id: prop-id})))

(define-read-only (get-property-listing (prop-id uint))
  (map-get? property-listings {property-id: prop-id}))

(define-read-only (calculate-developer-fee (price uint) (percentage uint))
  (/ (* price percentage) u100))

(define-read-only (get-developer-fee-info (prop-id uint))
  (default-to {original-developer: tx-sender, fee-percentage: u0}
    (map-get? developer-fees {property-id: prop-id})))

;; Core Functions

(define-public (land-mint (prop-id uint) (fee-percentage uint))
  (begin
    (asserts! (not (var-get metaverse-down)) ERR_METAVERSE_MAINTENANCE)
    (asserts! (validate-property-number prop-id) ERR_INVALID_PROPERTY_NUMBER)
    (asserts! (is-none (nft-get-owner? property-id prop-id)) (err u200))
    (asserts! (<= fee-percentage MAX_DEVELOPER_FEE) ERR_INVALID_DEVELOPER_FEE)
    (try! (nft-mint? property-id prop-id tx-sender))
    (map-set developer-fees
      {property-id: prop-id}
      {original-developer: tx-sender, fee-percentage: fee-percentage})
    (print {event: "land-developed", prop-id: prop-id, developer: tx-sender})
    (ok true)))

(define-public (land-list (prop-id uint) (land-price uint))
  (let ((owner (nft-get-owner? property-id prop-id)))
    (begin
      (asserts! (not (var-get metaverse-down)) ERR_METAVERSE_MAINTENANCE)
      (asserts! (validate-property-number prop-id) ERR_INVALID_PROPERTY_NUMBER)
      (asserts! (is-some owner) (err u205))
      (asserts! (is-eq (some tx-sender) owner) (err u201))
      (asserts! (and (>= land-price LAND_MIN_VALUE) (<= land-price LAND_MAX_VALUE)) ERR_INVALID_LAND_PRICE)
      (asserts! (not (is-property-listed prop-id)) ERR_PROPERTY_ALREADY_LISTED)
      (map-set property-listings
        {property-id: prop-id}
        {landowner: tx-sender, land-price: land-price, listed-on: stacks-block-height})
      (print {event: "property-listed", prop-id: prop-id, price: land-price, landowner: tx-sender})
      (ok true))))

(define-public (adjust-land-price (prop-id uint) (revised-price uint))
  (let (
    (listing (unwrap! (map-get? property-listings {property-id: prop-id}) ERR_PROPERTY_NOT_FOR_SALE))
    (current-height stacks-block-height)
  )
    (begin
      (asserts! (not (var-get metaverse-down)) ERR_METAVERSE_MAINTENANCE)
      (asserts! (validate-property-number prop-id) ERR_INVALID_PROPERTY_NUMBER)
      (asserts! (is-eq tx-sender (get landowner listing)) ERR_ACCESS_RESTRICTED)
      (asserts! (and (>= revised-price LAND_MIN_VALUE) (<= revised-price LAND_MAX_VALUE)) ERR_INVALID_LAND_PRICE)
      (asserts! (>= (- current-height (get listed-on listing)) PRICE_ADJUSTMENT_DELAY) ERR_PRICE_ADJUSTMENT_RESTRICTED)
      (map-set property-listings
        {property-id: prop-id}
        {landowner: tx-sender, land-price: revised-price, listed-on: current-height})
      (print {event: "land-price-adjusted", prop-id: prop-id, revised-price: revised-price})
      (ok true))))

(define-public (remove-property-listing (prop-id uint))
  (let ((listing (unwrap! (map-get? property-listings {property-id: prop-id}) ERR_PROPERTY_NOT_FOR_SALE)))
    (begin
      (asserts! (not (var-get metaverse-down)) ERR_METAVERSE_MAINTENANCE)
      (asserts! (validate-property-number prop-id) ERR_INVALID_PROPERTY_NUMBER)
      (asserts! (is-eq tx-sender (get landowner listing)) ERR_ACCESS_RESTRICTED)
      (map-delete property-listings {property-id: prop-id})
      (print {event: "property-delisted", prop-id: prop-id})
      (ok true))))

(define-public (land-acquire (prop-id uint))
  (let (
    (listing (unwrap! (map-get? property-listings {property-id: prop-id}) ERR_PROPERTY_NOT_FOR_SALE))
    (fee-info (default-to {original-developer: tx-sender, fee-percentage: u0} 
      (map-get? developer-fees {property-id: prop-id})))
    (purchaser tx-sender)
    (current-owner (get landowner listing))
  )
    (begin
      (asserts! (not (var-get metaverse-down)) ERR_METAVERSE_MAINTENANCE)
      (asserts! (validate-property-number prop-id) ERR_INVALID_PROPERTY_NUMBER)
      (asserts! (not (is-eq purchaser current-owner)) ERR_SELF_PURCHASE_BLOCKED)
      (asserts! (is-some (nft-get-owner? property-id prop-id)) (err u209))
      (let (
        (price (get land-price listing))
        (developer-fee (calculate-developer-fee price (get fee-percentage fee-info)))
        (owner-payment (- price developer-fee))
      )
        (asserts! (>= (stx-get-balance purchaser) price) ERR_INSUFFICIENT_FUNDS)
        ;; Transfer developer fee if applicable
        (if (> developer-fee u0)
          (try! (stx-transfer? developer-fee purchaser (get original-developer fee-info)))
          true)
        ;; Transfer remaining amount to current owner
        (try! (stx-transfer? owner-payment purchaser current-owner))
        ;; Transfer NFT to purchaser
        (match (nft-transfer? property-id prop-id current-owner purchaser)
          success (begin
            (map-delete property-listings {property-id: prop-id})
            (print {
              event: "land-acquired",
              prop-id: prop-id,
              purchaser: purchaser,
              previous-owner: current-owner,
              price: price,
              developer-fee: developer-fee
            })
            (ok true))
          error (begin
            (try! (stx-transfer? price current-owner purchaser))
            ERR_TRANSFER_UNSUCCESSFUL))))))

(define-public (transfer-property (prop-id uint) (recipient principal))
  (let ((owner (nft-get-owner? property-id prop-id)))
    (begin
      (asserts! (not (var-get metaverse-down)) ERR_METAVERSE_MAINTENANCE)
      (asserts! (validate-property-number prop-id) ERR_INVALID_PROPERTY_NUMBER)
      (asserts! (is-some owner) (err u206))
      (asserts! (is-eq (some tx-sender) owner) (err u204))
      (asserts! (not (is-eq recipient tx-sender)) ERR_SELF_PURCHASE_BLOCKED)
      (try! (nft-transfer? property-id prop-id tx-sender recipient))
      (print {event: "property-transferred", prop-id: prop-id, from: tx-sender, to: recipient})
      (ok true))))