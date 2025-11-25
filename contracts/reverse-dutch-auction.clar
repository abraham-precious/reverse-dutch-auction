;; Reverse Dutch Auction House
;; Sellers set maximum prices that automatically decrease over time until a buyer accepts

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-AUCTION-NOT-FOUND (err u101))
(define-constant ERR-AUCTION-EXPIRED (err u102))
(define-constant ERR-INVALID-PRICE (err u103))
(define-constant ERR-INVALID-DURATION (err u104))
(define-constant ERR-PAYMENT-FAILED (err u105))

;; Data vars
(define-data-var auction-nonce uint u0)

;; Data maps
(define-map auctions
    uint
    {
        seller: principal,
        item-name: (string-ascii 64),
        start-price: uint,
        min-price: uint,
        start-block: uint,
        end-block: uint,
        price-drop-per-block: uint,
        active: bool
    }
)

;; Read-only functions

;; Get auction details
(define-read-only (get-auction (auction-id uint))
    (map-get? auctions auction-id)
)

;; Calculate current price for an auction
(define-read-only (get-current-price (auction-id uint))
    (let
        (
            (auction (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
            (current-block burn-block-height)
            (start-block (get start-block auction))
            (blocks-elapsed (if (> current-block start-block)
                               (- current-block start-block)
                               u0))
            (price-reduction (* blocks-elapsed (get price-drop-per-block auction)))
            (calculated-price (if (> (get start-price auction) price-reduction)
                                 (- (get start-price auction) price-reduction)
                                 (get min-price auction)))
        )
        (ok (if (< calculated-price (get min-price auction))
               (get min-price auction)
               calculated-price))
    )
)

;; Check if auction is still active
(define-read-only (is-auction-active (auction-id uint))
    (let
        (
            (auction (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
            (current-block burn-block-height)
        )
        (ok (and
            (get active auction)
            (<= current-block (get end-block auction))
        ))
    )
)

;; Public functions

;; Create a new auction
(define-public (create-auction
    (item-name (string-ascii 64))
    (start-price uint)
    (min-price uint)
    (duration uint))
    (let
        (
            (auction-id (var-get auction-nonce))
            (current-block burn-block-height)
            (end-block (+ current-block duration))
            (price-drop-per-block (if (> duration u0)
                                     (/ (- start-price min-price) duration)
                                     u0))
        )
        ;; Validation
        (asserts! (> start-price min-price) ERR-INVALID-PRICE)
        (asserts! (> duration u0) ERR-INVALID-DURATION)

        ;; Create auction
        (map-set auctions auction-id
            {
                seller: tx-sender,
                item-name: item-name,
                start-price: start-price,
                min-price: min-price,
                start-block: current-block,
                end-block: end-block,
                price-drop-per-block: price-drop-per-block,
                active: true
            }
        )

        ;; Increment nonce
        (var-set auction-nonce (+ auction-id u1))

        (ok auction-id)
    )
)

;; Buy item at current price
(define-public (buy (auction-id uint))
    (let
        (
            (auction (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
            (current-price (unwrap! (get-current-price auction-id) ERR-AUCTION-NOT-FOUND))
            (seller (get seller auction))
            (current-block burn-block-height)
        )
        ;; Validation
        (asserts! (get active auction) ERR-AUCTION-EXPIRED)
        (asserts! (<= current-block (get end-block auction)) ERR-AUCTION-EXPIRED)

        ;; Transfer payment from buyer to seller
        (unwrap! (stx-transfer? current-price tx-sender seller) ERR-PAYMENT-FAILED)

        ;; Mark auction as inactive
        (map-set auctions auction-id
            (merge auction { active: false })
        )

        (ok current-price)
    )
)

;; Cancel auction (only seller)
(define-public (cancel-auction (auction-id uint))
    (let
        (
            (auction (unwrap! (map-get? auctions auction-id) ERR-AUCTION-NOT-FOUND))
        )
        ;; Only seller can cancel
        (asserts! (is-eq tx-sender (get seller auction)) ERR-NOT-AUTHORIZED)
        (asserts! (get active auction) ERR-AUCTION-EXPIRED)

        ;; Mark auction as inactive
        (map-set auctions auction-id
            (merge auction { active: false })
        )

        (ok true)
    )
)
