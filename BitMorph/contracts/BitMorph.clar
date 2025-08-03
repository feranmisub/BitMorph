;; BitMorph Smart Contract
;; A morphing system for digital assets on Stacks blockchain

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-MORPH (err u104))
(define-constant ERR-UNAUTHORIZED (err u105))
(define-constant ERR-MORPH-COOLDOWN (err u106))

;; Data Variables
(define-data-var contract-enabled bool true)
(define-data-var morph-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var next-asset-id uint u1)
(define-data-var morph-cooldown uint u144) ;; ~24 hours in blocks

;; Data Maps
(define-map assets
  { asset-id: uint }
  {
    owner: principal,
    asset-type: (string-ascii 50),
    morph-level: uint,
    morph-power: uint,
    created-at: uint,
    last-morph: uint,
    is-morphable: bool
  }
)

(define-map morph-recipes
  { from-type: (string-ascii 50), to-type: (string-ascii 50) }
  {
    cost: uint,
    min-level: uint,
    success-rate: uint,
    enabled: bool
  }
)

(define-map user-assets
  { user: principal }
  { asset-ids: (list 100 uint) }
)

;; Private Functions
(define-private (is-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (get-current-block)
  stacks-block-height
)

(define-private (can-morph (asset-id uint))
  (match (map-get? assets { asset-id: asset-id })
    asset-data
    (let ((last-morph (get last-morph asset-data))
          (current-block (get-current-block))
          (cooldown (var-get morph-cooldown)))
      (>= (- current-block last-morph) cooldown))
    false
  )
)

(define-private (calculate-morph-success (asset-id uint) (recipe-success-rate uint))
  (let ((asset-data (unwrap-panic (map-get? assets { asset-id: asset-id })))
        (morph-power (get morph-power asset-data))
        (base-rate recipe-success-rate)
        (bonus-rate (/ morph-power u10))
        (total-rate (+ base-rate bonus-rate)))
    (if (> total-rate u100)
        u100
        total-rate)
  )
)

(define-private (update-user-assets (user principal) (asset-id uint) (add bool))
  (let ((current-assets (default-to { asset-ids: (list) } 
                                   (map-get? user-assets { user: user }))))
    (if add
      (map-set user-assets 
               { user: user }
               { asset-ids: (unwrap-panic (as-max-len? 
                                          (append (get asset-ids current-assets) asset-id) 
                                          u100)) })
      (map-set user-assets 
               { user: user }
               { asset-ids: (filter is-not-target-id (get asset-ids current-assets)) })
    )
  )
)

(define-private (is-not-target-id (id uint))
  (not (is-eq id (var-get next-asset-id)))
)

;; Read-only Functions
(define-read-only (get-asset (asset-id uint))
  (map-get? assets { asset-id: asset-id })
)

(define-read-only (get-user-assets (user principal))
  (map-get? user-assets { user: user })
)

(define-read-only (get-morph-recipe (from-type (string-ascii 50)) (to-type (string-ascii 50)))
  (map-get? morph-recipes { from-type: from-type, to-type: to-type })
)

(define-read-only (get-contract-info)
  {
    enabled: (var-get contract-enabled),
    morph-fee: (var-get morph-fee),
    next-asset-id: (var-get next-asset-id),
    morph-cooldown: (var-get morph-cooldown),
    owner: CONTRACT-OWNER
  }
)

(define-read-only (can-asset-morph (asset-id uint))
  (and (var-get contract-enabled)
       (is-some (get-asset asset-id))
       (can-morph asset-id))
)

;; Public Functions
(define-public (create-asset (asset-type (string-ascii 50)) (initial-power uint))
  (let ((asset-id (var-get next-asset-id))
        (current-block (get-current-block)))
    (asserts! (var-get contract-enabled) ERR-OWNER-ONLY)
    (try! (stx-transfer? (var-get morph-fee) tx-sender CONTRACT-OWNER))
    
    (map-set assets
             { asset-id: asset-id }
             {
               owner: tx-sender,
               asset-type: asset-type,
               morph-level: u1,
               morph-power: initial-power,
               created-at: current-block,
               last-morph: current-block,
               is-morphable: true
             })
    
    (update-user-assets tx-sender asset-id true)
    (var-set next-asset-id (+ asset-id u1))
    (ok asset-id)
  )
)

(define-public (morph-asset (asset-id uint) (target-type (string-ascii 50)))
  (let ((asset-data (unwrap! (get-asset asset-id) ERR-NOT-FOUND))
        (current-type (get asset-type asset-data))
        (recipe (unwrap! (get-morph-recipe current-type target-type) ERR-INVALID-MORPH)))
    
    (asserts! (var-get contract-enabled) ERR-OWNER-ONLY)
    (asserts! (is-eq (get owner asset-data) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (get is-morphable asset-data) ERR-INVALID-MORPH)
    (asserts! (can-morph asset-id) ERR-MORPH-COOLDOWN)
    (asserts! (>= (get morph-level asset-data) (get min-level recipe)) ERR-INVALID-MORPH)
    (asserts! (get enabled recipe) ERR-INVALID-MORPH)
    
    (try! (stx-transfer? (get cost recipe) tx-sender CONTRACT-OWNER))
    
    (let ((success-rate (calculate-morph-success asset-id (get success-rate recipe)))
          (random-factor (mod (+ stacks-block-height (* asset-id u7) (get morph-power asset-data)) u100)))
      
      (if (<= random-factor success-rate)
        ;; Successful morph
        (begin
          (map-set assets
                   { asset-id: asset-id }
                   (merge asset-data {
                     asset-type: target-type,
                     morph-level: (+ (get morph-level asset-data) u1),
                     morph-power: (+ (get morph-power asset-data) u5),
                     last-morph: (get-current-block)
                   }))
          (ok { success: true, new-type: target-type }))
        ;; Failed morph
        (begin
          (map-set assets
                   { asset-id: asset-id }
                   (merge asset-data {
                     last-morph: (get-current-block)
                   }))
          (ok { success: false, new-type: current-type }))
      )
    )
  )
)

(define-public (transfer-asset (asset-id uint) (new-owner principal))
  (let ((asset-data (unwrap! (get-asset asset-id) ERR-NOT-FOUND)))
    (asserts! (is-eq (get owner asset-data) tx-sender) ERR-UNAUTHORIZED)
    
    (map-set assets
             { asset-id: asset-id }
             (merge asset-data { owner: new-owner }))
    
    (update-user-assets tx-sender asset-id false)
    (update-user-assets new-owner asset-id true)
    (ok true)
  )
)

;; Admin Functions
(define-public (set-morph-recipe (from-type (string-ascii 50)) 
                                (to-type (string-ascii 50))
                                (cost uint)
                                (min-level uint)
                                (success-rate uint)
                                (enabled bool))
  (begin
    (asserts! (is-owner) ERR-OWNER-ONLY)
    (asserts! (<= success-rate u100) ERR-INVALID-MORPH)
    
    (map-set morph-recipes
             { from-type: from-type, to-type: to-type }
             {
               cost: cost,
               min-level: min-level,
               success-rate: success-rate,
               enabled: enabled
             })
    (ok true)
  )
)

(define-public (set-contract-enabled (enabled bool))
  (begin
    (asserts! (is-owner) ERR-OWNER-ONLY)
    (var-set contract-enabled enabled)
    (ok true)
  )
)

(define-public (set-morph-fee (new-fee uint))
  (begin
    (asserts! (is-owner) ERR-OWNER-ONLY)
    (var-set morph-fee new-fee)
    (ok true)
  )
)

(define-public (set-morph-cooldown (new-cooldown uint))
  (begin
    (asserts! (is-owner) ERR-OWNER-ONLY)
    (var-set morph-cooldown new-cooldown)
    (ok true)
  )
)

;; Initialize default morph recipes
(map-set morph-recipes
         { from-type: "basic", to-type: "enhanced" }
         { cost: u2000000, min-level: u1, success-rate: u80, enabled: true })

(map-set morph-recipes
         { from-type: "enhanced", to-type: "legendary" }
         { cost: u5000000, min-level: u3, success-rate: u60, enabled: true })

(map-set morph-recipes
         { from-type: "legendary", to-type: "mythic" }
         { cost: u10000000, min-level: u5, success-rate: u40, enabled: true })