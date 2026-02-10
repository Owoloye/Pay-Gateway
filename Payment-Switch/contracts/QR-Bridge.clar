;; merchant-payment-gateway
;; Decentralized merchant payment gateway enabling businesses to accept cryptocurrency payments through QR-encoded transaction requests with on-chain settlement and comprehensive transaction tracking

(define-map merchant-registry
  { merchant-id: uint }
  {
    merchant-id: uint,
    business-name: (string-utf8 100),
    wallet-address: principal,
    active-status: bool,
    registered-at-block: uint
  }
)

(define-data-var merchant-id-nonce uint u0)

(define-map payment-ledger
  { payment-id: uint }
  {
    payment-id: uint,
    merchant-id: uint,
    amount-requested: uint,
    payment-currency: (string-ascii 10),
    settlement-status: (string-ascii 20),
    created-at-block: uint,
    recipient-wallet: principal
  }
)

(define-data-var payment-id-nonce uint u0)

(define-constant ERR-UNAUTHORIZED-ACCESS u100)
(define-constant ERR-MERCHANT-NOT-FOUND u101)
(define-constant ERR-INVALID-PAYMENT-REQUEST u102)
(define-constant ERR-PAYMENT-TRANSFER-FAILED u103)
(define-constant ERR-INVALID-BUSINESS-NAME u104)
(define-constant ERR-INVALID-AMOUNT u105)
(define-constant ERR-INVALID-CURRENCY u106)
(define-constant ERR-INVALID-MERCHANT-ID u107)
(define-constant ERR-INVALID-PAYMENT-ID u108)

(define-public (create-merchant-account (business-name (string-utf8 100)))
  (let
    (
      (current-nonce (var-get merchant-id-nonce))
      (new-merchant-id (+ current-nonce u1))
      (registrant-wallet tx-sender)
      (registration-block stacks-block-height)
    )
    (asserts! (> (len business-name) u0) (err ERR-INVALID-BUSINESS-NAME))
    (var-set merchant-id-nonce new-merchant-id)
    (map-set merchant-registry
      { merchant-id: new-merchant-id }
      {
        merchant-id: new-merchant-id,
        business-name: business-name,
        wallet-address: registrant-wallet,
        active-status: true,
        registered-at-block: registration-block
      }
    )
    (ok { merchant-id: new-merchant-id, wallet-address: registrant-wallet })
  )
)

(define-public (generate-qr-payment-request (merchant-id uint) (payment-amount uint) (currency-symbol (string-ascii 10)))
  (let
    (
      (validated-merchant-id merchant-id)
      (merchant-record (unwrap! (map-get? merchant-registry { merchant-id: validated-merchant-id }) (err ERR-MERCHANT-NOT-FOUND)))
      (merchant-wallet (get wallet-address merchant-record))
      (is-merchant-active (get active-status merchant-record))
      (current-payment-nonce (var-get payment-id-nonce))
      (new-payment-id (+ current-payment-nonce u1))
    )
    (asserts! (> validated-merchant-id u0) (err ERR-INVALID-MERCHANT-ID))
    (asserts! is-merchant-active (err ERR-MERCHANT-NOT-FOUND))
    (asserts! (> payment-amount u0) (err ERR-INVALID-AMOUNT))
    (asserts! (> (len currency-symbol) u0) (err ERR-INVALID-CURRENCY))
    (var-set payment-id-nonce new-payment-id)
    (map-set payment-ledger
      { payment-id: new-payment-id }
      {
        payment-id: new-payment-id,
        merchant-id: validated-merchant-id,
        amount-requested: payment-amount,
        payment-currency: currency-symbol,
        settlement-status: "pending",
        created-at-block: stacks-block-height,
        recipient-wallet: merchant-wallet
      }
    )
    (ok {
      payment-id: new-payment-id,
      merchant-id: validated-merchant-id,
      merchant-wallet: merchant-wallet,
      amount: payment-amount,
      token-type: currency-symbol
    })
  )
)

(define-public (settle-qr-payment (payment-id uint) (currency-symbol (string-ascii 10)))
  (let
    (
      (validated-payment-id payment-id)
      (payment-record (unwrap! (map-get? payment-ledger { payment-id: validated-payment-id }) (err ERR-INVALID-PAYMENT-REQUEST)))
      (expected-currency (get payment-currency payment-record))
      (settlement-amount (get amount-requested payment-record))
      (recipient-address (get recipient-wallet payment-record))
      (associated-merchant (get merchant-id payment-record))
      (payment-timestamp (get created-at-block payment-record))
      (payer-wallet tx-sender)
    )
    (asserts! (> validated-payment-id u0) (err ERR-INVALID-PAYMENT-ID))
    (asserts! (is-eq expected-currency currency-symbol) (err ERR-INVALID-PAYMENT-REQUEST))
    (if (is-eq currency-symbol "STX")
      (match (stx-transfer? settlement-amount payer-wallet recipient-address)
        success-result
          (begin
            (map-set payment-ledger
              { payment-id: validated-payment-id }
              {
                payment-id: validated-payment-id,
                merchant-id: associated-merchant,
                amount-requested: settlement-amount,
                payment-currency: expected-currency,
                settlement-status: "completed",
                created-at-block: payment-timestamp,
                recipient-wallet: recipient-address
              }
            )
            (ok true)
          )
        error-result (err ERR-PAYMENT-TRANSFER-FAILED)
      )
      (err ERR-PAYMENT-TRANSFER-FAILED)
    )
  )
)

(define-read-only (fetch-merchant-payment-history (merchant-id uint))
  (let
    (
      (merchant-exists (map-get? merchant-registry { merchant-id: merchant-id }))
    )
    (if (is-some merchant-exists)
      (ok merchant-id)
      (err ERR-MERCHANT-NOT-FOUND)
    )
  )
)

(define-read-only (fetch-merchant-profile (merchant-id uint))
  (map-get? merchant-registry { merchant-id: merchant-id })
)

(define-read-only (fetch-payment-record (payment-id uint))
  (map-get? payment-ledger { payment-id: payment-id })
)