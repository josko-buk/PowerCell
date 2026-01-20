;; title: PowerCell
;; version: 1.0.0
;; summary: Battery Life Cycle Data Tokenization
;; description: Tokenizes battery life cycle data, tracking manufacturing origin
;;              and recycling metrics on-chain for environmental derivatives.

;; traits
;;

;; token definitions
(define-fungible-token power-cell-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-BATTERY-NOT-FOUND (err u101))
(define-constant ERR-BATTERY-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-BATTERY-ALREADY-RECYCLED (err u104))
(define-constant ERR-INVALID-METRICS (err u105))
(define-constant ERR-NOT-BATTERY-OWNER (err u106))

;; Battery status constants
(define-constant STATUS-MANUFACTURED u1)
(define-constant STATUS-IN-USE u2)
(define-constant STATUS-END-OF-LIFE u3)
(define-constant STATUS-RECYCLED u4)

;; data vars
(define-data-var battery-counter uint u0)
(define-data-var total-recycled uint u0)
(define-data-var total-carbon-offset uint u0)

;; data maps

;; Battery registry - core battery information
(define-map batteries
    { battery-id: uint }
    {
        manufacturer: principal,
        owner: principal,
        manufacture-date: uint,
        battery-type: (string-ascii 50),
        capacity-kwh: uint,
        status: uint,
        origin-country: (string-ascii 3)
    }
)

;; Manufacturing metrics for each battery
(define-map manufacturing-metrics
    { battery-id: uint }
    {
        raw-materials-source: (string-ascii 100),
        carbon-footprint-kg: uint,
        energy-used-kwh: uint,
        water-used-liters: uint,
        certified-sustainable: bool
    }
)

;; Recycling metrics for batteries at end of life
(define-map recycling-metrics
    { battery-id: uint }
    {
        recycler: principal,
        recycle-date: uint,
        materials-recovered-kg: uint,
        lithium-recovered-kg: uint,
        cobalt-recovered-kg: uint,
        nickel-recovered-kg: uint,
        carbon-credits-earned: uint,
        recycling-efficiency-percent: uint
    }
)

;; Usage tracking for environmental derivatives
(define-map usage-history
    { battery-id: uint }
    {
        total-cycles: uint,
        total-energy-delivered-kwh: uint,
        current-health-percent: uint,
        last-update: uint
    }
)

;; Authorized manufacturers
(define-map authorized-manufacturers
    { manufacturer: principal }
    { authorized: bool }
)

;; Authorized recyclers
(define-map authorized-recyclers
    { recycler: principal }
    { authorized: bool }
)

;; public functions

;; Authorize a manufacturer (only contract owner)
(define-public (authorize-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-manufacturers { manufacturer: manufacturer } { authorized: true }))
    )
)

;; Revoke manufacturer authorization
(define-public (revoke-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-manufacturers { manufacturer: manufacturer } { authorized: false }))
    )
)

;; Authorize a recycler (only contract owner)
(define-public (authorize-recycler (recycler principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-recyclers { recycler: recycler } { authorized: true }))
    )
)

;; Revoke recycler authorization
(define-public (revoke-recycler (recycler principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-recyclers { recycler: recycler } { authorized: false }))
    )
)

;; Register a new battery (only authorized manufacturers)
(define-public (register-battery
    (battery-type (string-ascii 50))
    (capacity-kwh uint)
    (origin-country (string-ascii 3))
    (raw-materials-source (string-ascii 100))
    (carbon-footprint-kg uint)
    (energy-used-kwh uint)
    (water-used-liters uint)
    (certified-sustainable bool))
    (let
        (
            (battery-id (+ (var-get battery-counter) u1))
            (is-authorized (default-to { authorized: false }
                (map-get? authorized-manufacturers { manufacturer: tx-sender })))
        )
        (asserts! (get authorized is-authorized) ERR-NOT-AUTHORIZED)
        (asserts! (> capacity-kwh u0) ERR-INVALID-METRICS)

        ;; Create battery record
        (map-set batteries
            { battery-id: battery-id }
            {
                manufacturer: tx-sender,
                owner: tx-sender,
                manufacture-date: stacks-block-height,
                battery-type: battery-type,
                capacity-kwh: capacity-kwh,
                status: STATUS-MANUFACTURED,
                origin-country: origin-country
            }
        )

        ;; Store manufacturing metrics
        (map-set manufacturing-metrics
            { battery-id: battery-id }
            {
                raw-materials-source: raw-materials-source,
                carbon-footprint-kg: carbon-footprint-kg,
                energy-used-kwh: energy-used-kwh,
                water-used-liters: water-used-liters,
                certified-sustainable: certified-sustainable
            }
        )

        ;; Initialize usage history
        (map-set usage-history
            { battery-id: battery-id }
            {
                total-cycles: u0,
                total-energy-delivered-kwh: u0,
                current-health-percent: u100,
                last-update: stacks-block-height
            }
        )

        ;; Mint token representing the battery
        (try! (ft-mint? power-cell-token u1 tx-sender))

        ;; Update counter
        (var-set battery-counter battery-id)
        (ok battery-id)
    )
)

;; Transfer battery ownership
(define-public (transfer-battery (battery-id uint) (new-owner principal))
    (let
        (
            (battery (unwrap! (map-get? batteries { battery-id: battery-id }) ERR-BATTERY-NOT-FOUND))
        )
        (asserts! (is-eq (get owner battery) tx-sender) ERR-NOT-BATTERY-OWNER)
        (asserts! (not (is-eq (get status battery) STATUS-RECYCLED)) ERR-BATTERY-ALREADY-RECYCLED)

        ;; Update ownership
        (map-set batteries
            { battery-id: battery-id }
            (merge battery { owner: new-owner })
        )

        ;; Transfer token
        (try! (ft-transfer? power-cell-token u1 tx-sender new-owner))
        (ok true)
    )
)

;; Update battery status
(define-public (update-battery-status (battery-id uint) (new-status uint))
    (let
        (
            (battery (unwrap! (map-get? batteries { battery-id: battery-id }) ERR-BATTERY-NOT-FOUND))
        )
        (asserts! (is-eq (get owner battery) tx-sender) ERR-NOT-BATTERY-OWNER)
        (asserts! (and (>= new-status STATUS-MANUFACTURED) (<= new-status STATUS-END-OF-LIFE)) ERR-INVALID-STATUS)
        (asserts! (not (is-eq (get status battery) STATUS-RECYCLED)) ERR-BATTERY-ALREADY-RECYCLED)

        (map-set batteries
            { battery-id: battery-id }
            (merge battery { status: new-status })
        )
        (ok true)
    )
)

;; Update usage metrics (for environmental tracking)
(define-public (update-usage-metrics
    (battery-id uint)
    (cycles-added uint)
    (energy-delivered-kwh uint)
    (current-health uint))
    (let
        (
            (battery (unwrap! (map-get? batteries { battery-id: battery-id }) ERR-BATTERY-NOT-FOUND))
            (current-usage (unwrap! (map-get? usage-history { battery-id: battery-id }) ERR-BATTERY-NOT-FOUND))
        )
        (asserts! (is-eq (get owner battery) tx-sender) ERR-NOT-BATTERY-OWNER)
        (asserts! (not (is-eq (get status battery) STATUS-RECYCLED)) ERR-BATTERY-ALREADY-RECYCLED)
        (asserts! (<= current-health u100) ERR-INVALID-METRICS)

        (map-set usage-history
            { battery-id: battery-id }
            {
                total-cycles: (+ (get total-cycles current-usage) cycles-added),
                total-energy-delivered-kwh: (+ (get total-energy-delivered-kwh current-usage) energy-delivered-kwh),
                current-health-percent: current-health,
                last-update: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Record battery recycling (only authorized recyclers)
(define-public (recycle-battery
    (battery-id uint)
    (materials-recovered-kg uint)
    (lithium-recovered-kg uint)
    (cobalt-recovered-kg uint)
    (nickel-recovered-kg uint)
    (recycling-efficiency-percent uint))
    (let
        (
            (battery (unwrap! (map-get? batteries { battery-id: battery-id }) ERR-BATTERY-NOT-FOUND))
            (manufacturing (unwrap! (map-get? manufacturing-metrics { battery-id: battery-id }) ERR-BATTERY-NOT-FOUND))
            (is-authorized (default-to { authorized: false }
                (map-get? authorized-recyclers { recycler: tx-sender })))
            ;; Calculate carbon credits based on materials recovered and efficiency
            (carbon-credits (/ (* materials-recovered-kg recycling-efficiency-percent) u100))
        )
        (asserts! (get authorized is-authorized) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq (get status battery) STATUS-RECYCLED)) ERR-BATTERY-ALREADY-RECYCLED)
        (asserts! (<= recycling-efficiency-percent u100) ERR-INVALID-METRICS)

        ;; Update battery status to recycled
        (map-set batteries
            { battery-id: battery-id }
            (merge battery { status: STATUS-RECYCLED })
        )

        ;; Store recycling metrics
        (map-set recycling-metrics
            { battery-id: battery-id }
            {
                recycler: tx-sender,
                recycle-date: stacks-block-height,
                materials-recovered-kg: materials-recovered-kg,
                lithium-recovered-kg: lithium-recovered-kg,
                cobalt-recovered-kg: cobalt-recovered-kg,
                nickel-recovered-kg: nickel-recovered-kg,
                carbon-credits-earned: carbon-credits,
                recycling-efficiency-percent: recycling-efficiency-percent
            }
        )

        ;; Update global metrics
        (var-set total-recycled (+ (var-get total-recycled) u1))
        (var-set total-carbon-offset (+ (var-get total-carbon-offset) carbon-credits))

        (ok carbon-credits)
    )
)

;; read only functions

;; Get battery information
(define-read-only (get-battery (battery-id uint))
    (map-get? batteries { battery-id: battery-id })
)

;; Get manufacturing metrics
(define-read-only (get-manufacturing-metrics (battery-id uint))
    (map-get? manufacturing-metrics { battery-id: battery-id })
)

;; Get recycling metrics
(define-read-only (get-recycling-metrics (battery-id uint))
    (map-get? recycling-metrics { battery-id: battery-id })
)

;; Get usage history
(define-read-only (get-usage-history (battery-id uint))
    (map-get? usage-history { battery-id: battery-id })
)

;; Get total batteries registered
(define-read-only (get-total-batteries)
    (var-get battery-counter)
)

;; Get total recycled batteries
(define-read-only (get-total-recycled)
    (var-get total-recycled)
)

;; Get total carbon offset from recycling
(define-read-only (get-total-carbon-offset)
    (var-get total-carbon-offset)
)

;; Check if manufacturer is authorized
(define-read-only (is-manufacturer-authorized (manufacturer principal))
    (default-to false
        (get authorized (map-get? authorized-manufacturers { manufacturer: manufacturer })))
)

;; Check if recycler is authorized
(define-read-only (is-recycler-authorized (recycler principal))
    (default-to false
        (get authorized (map-get? authorized-recyclers { recycler: recycler })))
)

;; Get battery lifecycle summary (for environmental derivatives)
(define-read-only (get-battery-lifecycle-summary (battery-id uint))
    (let
        (
            (battery (map-get? batteries { battery-id: battery-id }))
            (manufacturing (map-get? manufacturing-metrics { battery-id: battery-id }))
            (recycling (map-get? recycling-metrics { battery-id: battery-id }))
            (usage (map-get? usage-history { battery-id: battery-id }))
        )
        {
            battery: battery,
            manufacturing: manufacturing,
            recycling: recycling,
            usage: usage
        }
    )
)

;; Calculate environmental score for a battery (0-100)
(define-read-only (get-environmental-score (battery-id uint))
    (let
        (
            (manufacturing (map-get? manufacturing-metrics { battery-id: battery-id }))
            (recycling (map-get? recycling-metrics { battery-id: battery-id }))
            (usage (map-get? usage-history { battery-id: battery-id }))
        )
        (match manufacturing
            mfg-data
            (let
                (
                    (sustainability-bonus (if (get certified-sustainable mfg-data) u20 u0))
                    (carbon-score (if (< (get carbon-footprint-kg mfg-data) u1000) u30 u15))
                    (recycling-score (match recycling
                        rec-data (get recycling-efficiency-percent rec-data)
                        u0))
                    (usage-score (match usage
                        use-data (/ (get current-health-percent use-data) u2)
                        u25))
                )
                (ok (+ sustainability-bonus (+ carbon-score (+ (/ recycling-score u2) usage-score))))
            )
            (err ERR-BATTERY-NOT-FOUND)
        )
    )
)

;; Get token balance for an address
(define-read-only (get-balance (account principal))
    (ft-get-balance power-cell-token account)
)

;; Get token name
(define-read-only (get-token-name)
    (ok "PowerCell Token")
)

;; Get token symbol
(define-read-only (get-token-symbol)
    (ok "PCELL")
)

;; private functions
;;
