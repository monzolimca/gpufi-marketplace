;; GPU Marketplace Smart Contract
;; A decentralized marketplace for tokenizing and renting GPU computing resources

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-gpu-not-available (err u105))
(define-constant err-rental-not-active (err u106))
(define-constant err-rental-expired (err u107))
(define-constant err-already-exists (err u108))
(define-constant err-invalid-duration (err u109))
(define-constant err-invalid-specs (err u110))

;; Data Variables
(define-data-var next-gpu-id uint u1)
(define-data-var next-rental-id uint u1)
(define-data-var platform-fee-percentage uint u250) ;; 2.5%
(define-data-var total-platform-fees uint u0)

;; Data Maps
;; GPU Registry
(define-map gpus
  { gpu-id: uint }
  {
    owner: principal,
    model: (string-ascii 50),
    compute-units: uint,
    memory-gb: uint,
    price-per-hour: uint,
    is-available: bool,
    total-hours-rented: uint,
    rating: uint,
    total-ratings: uint
  }
)

;; Active Rentals
(define-map rentals
  { rental-id: uint }
  {
    renter: principal,
    gpu-id: uint,
    start-block: uint,
    duration-hours: uint,
    total-cost: uint,
    is-active: bool
  }
)

;; User Balances (for escrow)
(define-map user-balances
  { user: principal }
  { balance: uint }
)

;; Provider Statistics
(define-map provider-stats
  { provider: principal }
  {
    total-gpus: uint,
    total-earnings: uint,
    reputation-score: uint,
    is-verified: bool
  }
)

;; Rental History
(define-map rental-history
  { user: principal, index: uint }
  { rental-id: uint }
)

(define-map user-rental-count
  { user: principal }
  { count: uint }
)

;; Private Functions

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u10000)
)

;; Get current block height
(define-private (get-current-block)
  stacks-block-height
)

;; Update provider statistics
(define-private (update-provider-stats (provider principal) (earnings uint))
  (let
    (
      (current-stats (default-to
        { total-gpus: u0, total-earnings: u0, reputation-score: u0, is-verified: false }
        (map-get? provider-stats { provider: provider })
      ))
    )
    (map-set provider-stats
      { provider: provider }
      (merge current-stats { total-earnings: (+ (get total-earnings current-stats) earnings) })
    )
  )
)

;; Add rental to history
(define-private (add-to-rental-history (user principal) (rental-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-rental-count { user: user }))))
    )
    (map-set rental-history
      { user: user, index: current-count }
      { rental-id: rental-id }
    )
    (map-set user-rental-count
      { user: user }
      { count: (+ current-count u1) }
    )
  )
)

;; Public Functions

;; Register a new GPU
(define-public (register-gpu (model (string-ascii 50)) (compute-units uint) (memory-gb uint) (price-per-hour uint))
  (let
    (
      (gpu-id (var-get next-gpu-id))
    )
    (asserts! (> compute-units u0) err-invalid-specs)
    (asserts! (> memory-gb u0) err-invalid-specs)
    (asserts! (> price-per-hour u0) err-invalid-amount)
    
    (map-set gpus
      { gpu-id: gpu-id }
      {
        owner: tx-sender,
        model: model,
        compute-units: compute-units,
        memory-gb: memory-gb,
        price-per-hour: price-per-hour,
        is-available: true,
        total-hours-rented: u0,
        rating: u0,
        total-ratings: u0
      }
    )
    
    ;; Update provider stats
    (let
      (
        (current-stats (default-to
          { total-gpus: u0, total-earnings: u0, reputation-score: u0, is-verified: false }
          (map-get? provider-stats { provider: tx-sender })
        ))
      )
      (map-set provider-stats
        { provider: tx-sender }
        (merge current-stats { total-gpus: (+ (get total-gpus current-stats) u1) })
      )
    )
    
    (var-set next-gpu-id (+ gpu-id u1))
    (ok gpu-id)
  )
)

;; Update GPU availability
(define-public (update-gpu-availability (gpu-id uint) (is-available bool))
  (let
    (
      (gpu-data (unwrap! (map-get? gpus { gpu-id: gpu-id }) err-not-found))
    )
    (asserts! (is-eq (get owner gpu-data) tx-sender) err-unauthorized)
    
    (map-set gpus
      { gpu-id: gpu-id }
      (merge gpu-data { is-available: is-available })
    )
    (ok true)
  )
)

;; Update GPU pricing
(define-public (update-gpu-price (gpu-id uint) (new-price uint))
  (let
    (
      (gpu-data (unwrap! (map-get? gpus { gpu-id: gpu-id }) err-not-found))
    )
    (asserts! (is-eq (get owner gpu-data) tx-sender) err-unauthorized)
    (asserts! (> new-price u0) err-invalid-amount)
    
    (map-set gpus
      { gpu-id: gpu-id }
      (merge gpu-data { price-per-hour: new-price })
    )
    (ok true)
  )
)

;; Deposit funds for rental
(define-public (deposit-funds (amount uint))
  (let
    (
      (current-balance (default-to u0 (get balance (map-get? user-balances { user: tx-sender }))))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; In a real implementation, this would transfer STX from the user
    (map-set user-balances
      { user: tx-sender }
      { balance: (+ current-balance amount) }
    )
    (ok true)
  )
)

;; Withdraw funds
(define-public (withdraw-funds (amount uint))
  (let
    (
      (current-balance (default-to u0 (get balance (map-get? user-balances { user: tx-sender }))))
    )
    (asserts! (>= current-balance amount) err-insufficient-funds)
    
    (map-set user-balances
      { user: tx-sender }
      { balance: (- current-balance amount) }
    )
    ;; In a real implementation, this would transfer STX back to the user
    (ok true)
  )
)

;; Rent a GPU
(define-public (rent-gpu (gpu-id uint) (duration-hours uint))
  (let
    (
      (gpu-data (unwrap! (map-get? gpus { gpu-id: gpu-id }) err-not-found))
      (rental-id (var-get next-rental-id))
      (total-cost (* (get price-per-hour gpu-data) duration-hours))
      (platform-fee (calculate-platform-fee total-cost))
      (provider-payment (- total-cost platform-fee))
      (user-balance (default-to u0 (get balance (map-get? user-balances { user: tx-sender }))))
    )
    (asserts! (get is-available gpu-data) err-gpu-not-available)
    (asserts! (> duration-hours u0) err-invalid-duration)
    (asserts! (>= user-balance total-cost) err-insufficient-funds)
    
    ;; Deduct cost from user balance
    (map-set user-balances
      { user: tx-sender }
      { balance: (- user-balance total-cost) }
    )
    
    ;; Create rental record
    (map-set rentals
      { rental-id: rental-id }
      {
        renter: tx-sender,
        gpu-id: gpu-id,
        start-block: (get-current-block),
        duration-hours: duration-hours,
        total-cost: total-cost,
        is-active: true
      }
    )
    
    ;; Update GPU status
    (map-set gpus
      { gpu-id: gpu-id }
      (merge gpu-data {
        is-available: false,
        total-hours-rented: (+ (get total-hours-rented gpu-data) duration-hours)
      })
    )
    
    ;; Pay provider
    (let
      (
        (provider-balance (default-to u0 (get balance (map-get? user-balances { user: (get owner gpu-data) }))))
      )
      (map-set user-balances
        { user: (get owner gpu-data) }
        { balance: (+ provider-balance provider-payment) }
      )
    )
    
    ;; Collect platform fee
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    ;; Update provider stats
    (update-provider-stats (get owner gpu-data) provider-payment)
    
    ;; Add to rental history
    (add-to-rental-history tx-sender rental-id)
    
    (var-set next-rental-id (+ rental-id u1))
    (ok rental-id)
  )
)

;; End rental (for GPU owner or after expiration)
(define-public (end-rental (rental-id uint))
  (let
    (
      (rental-data (unwrap! (map-get? rentals { rental-id: rental-id }) err-not-found))
      (gpu-data (unwrap! (map-get? gpus { gpu-id: (get gpu-id rental-data) }) err-not-found))
    )
    (asserts! (get is-active rental-data) err-rental-not-active)
    
    ;; Allow GPU owner or contract owner to end rental
    (asserts! (or 
      (is-eq tx-sender (get owner gpu-data))
      (is-eq tx-sender contract-owner)
    ) err-unauthorized)
    
    ;; Mark rental as inactive
    (map-set rentals
      { rental-id: rental-id }
      (merge rental-data { is-active: false })
    )
    
    ;; Make GPU available again
    (map-set gpus
      { gpu-id: (get gpu-id rental-data) }
      (merge gpu-data { is-available: true })
    )
    
    (ok true)
  )
)

;; Rate a GPU after rental
(define-public (rate-gpu (rental-id uint) (rating uint))
  (let
    (
      (rental-data (unwrap! (map-get? rentals { rental-id: rental-id }) err-not-found))
      (gpu-data (unwrap! (map-get? gpus { gpu-id: (get gpu-id rental-data) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get renter rental-data)) err-unauthorized)
    (asserts! (not (get is-active rental-data)) err-rental-not-active)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-amount)
    
    (let
      (
        (current-rating (get rating gpu-data))
        (total-ratings (get total-ratings gpu-data))
        (new-total-ratings (+ total-ratings u1))
        (new-rating (/ (+ (* current-rating total-ratings) rating) new-total-ratings))
      )
      (map-set gpus
        { gpu-id: (get gpu-id rental-data) }
        (merge gpu-data {
          rating: new-rating,
          total-ratings: new-total-ratings
        })
      )
    )
    (ok true)
  )
)

;; Read-only functions

;; Get GPU information
(define-read-only (get-gpu (gpu-id uint))
  (map-get? gpus { gpu-id: gpu-id })
)

;; Get rental information
(define-read-only (get-rental (rental-id uint))
  (map-get? rentals { rental-id: rental-id })
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
  (default-to u0 (get balance (map-get? user-balances { user: user })))
)

;; Get provider stats
(define-read-only (get-provider-stats (provider principal))
  (map-get? provider-stats { provider: provider })
)

;; Get total platform fees
(define-read-only (get-total-platform-fees)
  (var-get total-platform-fees)
)

;; Get platform fee percentage
(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

;; Admin functions (contract owner only)

;; Update platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Withdraw platform fees
(define-public (withdraw-platform-fees)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (fees (var-get total-platform-fees))
        (owner-balance (default-to u0 (get balance (map-get? user-balances { user: contract-owner }))))
      )
      (map-set user-balances
        { user: contract-owner }
        { balance: (+ owner-balance fees) }
      )
      (var-set total-platform-fees u0)
      (ok fees)
    )
  )
)
