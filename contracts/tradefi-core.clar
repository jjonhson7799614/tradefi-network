;; TradeFi Network - On-Chain Local Trade Network Core Contract
;; Enables peer-to-peer trading and community barter on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-item-not-found (err u101))
(define-constant err-invalid-status (err u102))
(define-constant err-offer-not-found (err u103))
(define-constant err-already-traded (err u104))
(define-constant err-invalid-item (err u105))
(define-constant err-self-trade (err u106))
(define-constant err-invalid-offer (err u107))
(define-constant err-item-not-available (err u108))

;; Item status codes
(define-constant status-available u1)
(define-constant status-pending u2)
(define-constant status-traded u3)
(define-constant status-cancelled u4)

;; Offer status codes
(define-constant offer-status-pending u1)
(define-constant offer-status-accepted u2)
(define-constant offer-status-rejected u3)
(define-constant offer-status-cancelled u4)

;; Data Variables
(define-data-var item-id-nonce uint u0)
(define-data-var offer-id-nonce uint u0)
(define-data-var trade-id-nonce uint u0)

;; Data Maps

;; Items listed for trade
(define-map items
  { item-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    category: (string-ascii 50),
    description: (string-ascii 500),
    desired-items: (string-ascii 500),
    status: uint,
    listed-at: uint,
    traded-at: (optional uint)
  }
)

;; Trade offers made on items
(define-map offers
  { offer-id: uint }
  {
    item-id: uint,
    offerer: principal,
    offer-description: (string-ascii 500),
    status: uint,
    created-at: uint,
    resolved-at: (optional uint)
  }
)

;; User profiles and reputation
(define-map user-profiles
  { user: principal }
  {
    items-listed: uint,
    trades-completed: uint,
    trades-initiated: uint,
    reputation-score: uint,
    joined-at: uint
  }
)

;; Trade history records
(define-map trade-records
  { trade-id: uint }
  {
    item-id: uint,
    offer-id: uint,
    seller: principal,
    buyer: principal,
    item-title: (string-ascii 100),
    offer-description: (string-ascii 500),
    completed-at: uint
  }
)

;; Item offers index (item-id -> list of offer-ids)
(define-map item-offers
  { item-id: uint, offer-id: uint }
  { exists: bool }
)

;; User items index (user -> list of item-ids)
(define-map user-items
  { user: principal, item-id: uint }
  { exists: bool }
)

;; Read-only functions

;; Get item details
(define-read-only (get-item (item-id uint))
  (map-get? items { item-id: item-id })
)

;; Get offer details
(define-read-only (get-offer (offer-id uint))
  (map-get? offers { offer-id: offer-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

;; Get trade record
(define-read-only (get-trade-record (trade-id uint))
  (map-get? trade-records { trade-id: trade-id })
)

;; Get current item nonce
(define-read-only (get-item-nonce)
  (ok (var-get item-id-nonce))
)

;; Get current offer nonce
(define-read-only (get-offer-nonce)
  (ok (var-get offer-id-nonce))
)

;; Get current trade nonce
(define-read-only (get-trade-nonce)
  (ok (var-get trade-id-nonce))
)

;; Check if user has listed an item
(define-read-only (has-user-item (user principal) (item-id uint))
  (default-to false (get exists (map-get? user-items { user: user, item-id: item-id })))
)

;; Check if item has an offer
(define-read-only (has-item-offer (item-id uint) (offer-id uint))
  (default-to false (get exists (map-get? item-offers { item-id: item-id, offer-id: offer-id })))
)

;; Private functions

;; Initialize user profile if not exists
(define-private (ensure-user-profile (user principal))
  (match (map-get? user-profiles { user: user })
    profile true
    (begin
      (map-set user-profiles
        { user: user }
        {
          items-listed: u0,
          trades-completed: u0,
          trades-initiated: u0,
          reputation-score: u100,
          joined-at: burn-block-height
        }
      )
      true
    )
  )
)

;; Update user stats after listing
(define-private (increment-items-listed (user principal))
  (let ((profile (unwrap! (map-get? user-profiles { user: user }) false)))
    (map-set user-profiles
      { user: user }
      (merge profile { items-listed: (+ (get items-listed profile) u1) })
    )
    true
  )
)

;; Update user stats after trade initiation
(define-private (increment-trades-initiated (user principal))
  (let ((profile (unwrap! (map-get? user-profiles { user: user }) false)))
    (map-set user-profiles
      { user: user }
      (merge profile { trades-initiated: (+ (get trades-initiated profile) u1) })
    )
    true
  )
)

;; Update user stats after completing trade
(define-private (increment-trades-completed (user principal) (reputation-increase uint))
  (let ((profile (unwrap! (map-get? user-profiles { user: user }) false)))
    (map-set user-profiles
      { user: user }
      (merge profile {
        trades-completed: (+ (get trades-completed profile) u1),
        reputation-score: (+ (get reputation-score profile) reputation-increase)
      })
    )
    true
  )
)

;; Public functions

;; List a new item for trade
(define-public (list-item (title (string-ascii 100)) (category (string-ascii 50)) (description (string-ascii 500)) (desired-items (string-ascii 500)))
  (let
    (
      (new-item-id (+ (var-get item-id-nonce) u1))
      (sender tx-sender)
    )
    ;; Ensure user profile exists
    (asserts! (ensure-user-profile sender) err-not-authorized)
    
    ;; Create the item
    (map-set items
      { item-id: new-item-id }
      {
        owner: sender,
        title: title,
        category: category,
        description: description,
        desired-items: desired-items,
        status: status-available,
        listed-at: burn-block-height,
        traded-at: none
      }
    )
    
    ;; Index item under user
    (map-set user-items
      { user: sender, item-id: new-item-id }
      { exists: true }
    )
    
    ;; Update user stats
    (asserts! (increment-items-listed sender) err-not-authorized)
    
    ;; Increment nonce
    (var-set item-id-nonce new-item-id)
    
    (ok new-item-id)
  )
)

;; Make an offer on an item
(define-public (make-offer (item-id uint) (offer-description (string-ascii 500)))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
      (new-offer-id (+ (var-get offer-id-nonce) u1))
      (sender tx-sender)
    )
    ;; Validate item is available
    (asserts! (is-eq (get status item) status-available) err-item-not-available)
    
    ;; Cannot make offer on own item
    (asserts! (not (is-eq sender (get owner item))) err-self-trade)
    
    ;; Ensure user profile exists
    (asserts! (ensure-user-profile sender) err-not-authorized)
    
    ;; Create the offer
    (map-set offers
      { offer-id: new-offer-id }
      {
        item-id: item-id,
        offerer: sender,
        offer-description: offer-description,
        status: offer-status-pending,
        created-at: burn-block-height,
        resolved-at: none
      }
    )
    
    ;; Index offer under item
    (map-set item-offers
      { item-id: item-id, offer-id: new-offer-id }
      { exists: true }
    )
    
    ;; Update user stats
    (asserts! (increment-trades-initiated sender) err-not-authorized)
    
    ;; Increment nonce
    (var-set offer-id-nonce new-offer-id)
    
    (ok new-offer-id)
  )
)

;; Accept an offer and complete the trade
(define-public (accept-offer (item-id uint) (offer-id uint))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
      (offer (unwrap! (map-get? offers { offer-id: offer-id }) err-offer-not-found))
      (new-trade-id (+ (var-get trade-id-nonce) u1))
      (sender tx-sender)
      (buyer (get offerer offer))
    )
    ;; Only item owner can accept offers
    (asserts! (is-eq sender (get owner item)) err-not-authorized)
    
    ;; Validate item is available
    (asserts! (is-eq (get status item) status-available) err-item-not-available)
    
    ;; Validate offer is pending
    (asserts! (is-eq (get status offer) offer-status-pending) err-invalid-offer)
    
    ;; Validate offer is for this item
    (asserts! (is-eq (get item-id offer) item-id) err-invalid-offer)
    
    ;; Update item status
    (map-set items
      { item-id: item-id }
      (merge item {
        status: status-traded,
        traded-at: (some burn-block-height)
      })
    )
    
    ;; Update offer status
    (map-set offers
      { offer-id: offer-id }
      (merge offer {
        status: offer-status-accepted,
        resolved-at: (some burn-block-height)
      })
    )
    
    ;; Create trade record
    (map-set trade-records
      { trade-id: new-trade-id }
      {
        item-id: item-id,
        offer-id: offer-id,
        seller: sender,
        buyer: buyer,
        item-title: (get title item),
        offer-description: (get offer-description offer),
        completed-at: burn-block-height
      }
    )
    
    ;; Update user reputations
    (asserts! (increment-trades-completed sender u10) err-not-authorized)
    (asserts! (increment-trades-completed buyer u10) err-not-authorized)
    
    ;; Increment trade nonce
    (var-set trade-id-nonce new-trade-id)
    
    (ok new-trade-id)
  )
)

;; Reject an offer
(define-public (reject-offer (item-id uint) (offer-id uint))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
      (offer (unwrap! (map-get? offers { offer-id: offer-id }) err-offer-not-found))
      (sender tx-sender)
    )
    ;; Only item owner can reject offers
    (asserts! (is-eq sender (get owner item)) err-not-authorized)
    
    ;; Validate offer is pending
    (asserts! (is-eq (get status offer) offer-status-pending) err-invalid-offer)
    
    ;; Validate offer is for this item
    (asserts! (is-eq (get item-id offer) item-id) err-invalid-offer)
    
    ;; Update offer status
    (map-set offers
      { offer-id: offer-id }
      (merge offer {
        status: offer-status-rejected,
        resolved-at: (some burn-block-height)
      })
    )
    
    (ok true)
  )
)

;; Cancel an offer (by offerer)
(define-public (cancel-offer (offer-id uint))
  (let
    (
      (offer (unwrap! (map-get? offers { offer-id: offer-id }) err-offer-not-found))
      (sender tx-sender)
    )
    ;; Only offerer can cancel
    (asserts! (is-eq sender (get offerer offer)) err-not-authorized)
    
    ;; Validate offer is pending
    (asserts! (is-eq (get status offer) offer-status-pending) err-invalid-offer)
    
    ;; Update offer status
    (map-set offers
      { offer-id: offer-id }
      (merge offer {
        status: offer-status-cancelled,
        resolved-at: (some burn-block-height)
      })
    )
    
    (ok true)
  )
)

;; Cancel item listing (by owner)
(define-public (cancel-item (item-id uint))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
      (sender tx-sender)
    )
    ;; Only owner can cancel
    (asserts! (is-eq sender (get owner item)) err-not-authorized)
    
    ;; Can only cancel available items
    (asserts! (is-eq (get status item) status-available) err-invalid-status)
    
    ;; Update item status
    (map-set items
      { item-id: item-id }
      (merge item { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Update item details (by owner, only if still available)
(define-public (update-item (item-id uint) (title (string-ascii 100)) (category (string-ascii 50)) (description (string-ascii 500)) (desired-items (string-ascii 500)))
  (let
    (
      (item (unwrap! (map-get? items { item-id: item-id }) err-item-not-found))
      (sender tx-sender)
    )
    ;; Only owner can update
    (asserts! (is-eq sender (get owner item)) err-not-authorized)
    
    ;; Can only update available items
    (asserts! (is-eq (get status item) status-available) err-invalid-status)
    
    ;; Update item
    (map-set items
      { item-id: item-id }
      (merge item {
        title: title,
        category: category,
        description: description,
        desired-items: desired-items
      })
    )
    
    (ok true)
  )
)

;; title: tradefi-core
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

