;; title: FuelFlow
;; version: 1.0.0
;; summary: Hydrogen economy protocol for synthetic exposure to fuel cell technology
;; description: A protocol providing synthetic exposure to fuel cell proliferation,
;;              clean fuel infrastructure, and hydrogen adoption through tokenized
;;              assets and staking mechanisms.

;; =====================
;; TRAITS
;; =====================

;; =====================
;; TOKEN DEFINITIONS
;; =====================

;; FLOW token - Main protocol token representing hydrogen economy exposure
(define-fungible-token FLOW)

;; H2-INDEX token - Synthetic index token tracking hydrogen adoption metrics
(define-fungible-token H2-INDEX)

;; =====================
;; CONSTANTS
;; =====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-POOL-EMPTY (err u103))
(define-constant ERR-ALREADY-STAKED (err u104))
(define-constant ERR-NOT-STAKED (err u105))
(define-constant ERR-LOCK-PERIOD-ACTIVE (err u106))
(define-constant ERR-INVALID-PRICE (err u107))
(define-constant ERR-PAUSED (err u108))
(define-constant ERR-ZERO-AMOUNT (err u109))

;; Protocol constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant PROTOCOL-FEE-BPS u50) ;; 0.5% fee in basis points
(define-constant MIN-STAKE-AMOUNT u1000000) ;; Minimum 1 FLOW token (6 decimals)
(define-constant LOCK-PERIOD-BLOCKS u4320) ;; ~30 days at 10 min blocks
(define-constant MAX-SUPPLY u100000000000000) ;; 100 million tokens (6 decimals)
(define-constant INITIAL-EXCHANGE-RATE u1000000) ;; 1:1 initial rate (6 decimals)

;; Sector weights for synthetic index (basis points, total = 10000)
(define-constant FUEL-CELL-WEIGHT u4000) ;; 40%
(define-constant INFRASTRUCTURE-WEIGHT u3500) ;; 35%
(define-constant ADOPTION-WEIGHT u2500) ;; 25%

;; =====================
;; DATA VARIABLES
;; =====================

;; Protocol state
(define-data-var protocol-paused bool false)
(define-data-var total-staked uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var rewards-per-block uint u100000) ;; 0.1 FLOW per block
(define-data-var last-reward-block uint u0)
(define-data-var accumulated-rewards-per-share uint u0)

;; Index tracking variables
(define-data-var fuel-cell-index uint u1000000) ;; Base index 1.0 (6 decimals)
(define-data-var infrastructure-index uint u1000000)
(define-data-var adoption-index uint u1000000)
(define-data-var h2-composite-index uint u1000000)

;; Treasury and fees
(define-data-var treasury-balance uint u0)
(define-data-var protocol-fees-collected uint u0)

;; =====================
;; DATA MAPS
;; =====================

;; User staking positions
(define-map staking-positions principal
    {
        amount: uint,
        start-block: uint,
        reward-debt: uint,
        pending-rewards: uint
    }
)

;; User H2-INDEX holdings history
(define-map user-index-positions principal
    {
        amount: uint,
        entry-price: uint,
        last-updated: uint
    }
)

;; Authorized operators for protocol management
(define-map authorized-operators principal bool)

;; =====================
;; PRIVATE FUNCTIONS
;; =====================

;; Calculate weighted composite index
(define-private (calculate-composite-index)
    (let (
        (fuel-cell-component (/ (* (var-get fuel-cell-index) FUEL-CELL-WEIGHT) u10000))
        (infra-component (/ (* (var-get infrastructure-index) INFRASTRUCTURE-WEIGHT) u10000))
        (adoption-component (/ (* (var-get adoption-index) ADOPTION-WEIGHT) u10000))
    )
        (+ (+ fuel-cell-component infra-component) adoption-component)
    )
)

;; Update accumulated rewards
(define-private (update-rewards)
    (let (
        (current-block burn-block-height)
        (last-block (var-get last-reward-block))
        (total-stake (var-get total-staked))
    )
        (if (and (> current-block last-block) (> total-stake u0))
            (let (
                (blocks-elapsed (- current-block last-block))
                (rewards (* blocks-elapsed (var-get rewards-per-block)))
                (rewards-per-share-increment (/ (* rewards u1000000000000) total-stake))
            )
                (var-set accumulated-rewards-per-share
                    (+ (var-get accumulated-rewards-per-share) rewards-per-share-increment))
                (var-set last-reward-block current-block)
                true
            )
            false
        )
    )
)

;; Calculate pending rewards for a user
(define-private (calculate-pending-rewards (user principal))
    (match (map-get? staking-positions user)
        position
            (let (
                (staked-amount (get amount position))
                (reward-debt (get reward-debt position))
                (accumulated (var-get accumulated-rewards-per-share))
                (gross-rewards (/ (* staked-amount accumulated) u1000000000000))
            )
                (if (> gross-rewards reward-debt)
                    (- gross-rewards reward-debt)
                    u0
                )
            )
        u0
    )
)

;; Check if caller is authorized
(define-private (is-authorized (caller principal))
    (or
        (is-eq caller CONTRACT-OWNER)
        (default-to false (map-get? authorized-operators caller))
    )
)

;; Calculate fee amount
(define-private (calculate-fee (amount uint))
    (/ (* amount PROTOCOL-FEE-BPS) u10000)
)

;; =====================
;; PUBLIC FUNCTIONS
;; =====================

;; Mint FLOW tokens (owner only - for initial distribution)
(define-public (mint-flow (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (asserts! (<= (+ (ft-get-supply FLOW) amount) MAX-SUPPLY) ERR-INVALID-AMOUNT)
        (ft-mint? FLOW amount recipient)
    )
)

;; Stake FLOW tokens to earn rewards
(define-public (stake-flow (amount uint))
    (let (
        (sender tx-sender)
        (current-position (map-get? staking-positions sender))
    )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (>= amount MIN-STAKE-AMOUNT) ERR-INVALID-AMOUNT)

        ;; Update global rewards first
        (unwrap-panic (ok (update-rewards)))

        ;; Transfer tokens to contract
        (try! (ft-transfer? FLOW amount sender (as-contract tx-sender)))

        ;; Update staking position
        (match current-position
            existing-position
                (let (
                    (pending (calculate-pending-rewards sender))
                    (new-amount (+ (get amount existing-position) amount))
                    (new-reward-debt (/ (* new-amount (var-get accumulated-rewards-per-share)) u1000000000000))
                )
                    (map-set staking-positions sender {
                        amount: new-amount,
                        start-block: (get start-block existing-position),
                        reward-debt: new-reward-debt,
                        pending-rewards: (+ (get pending-rewards existing-position) pending)
                    })
                )
            ;; New staking position
            (map-set staking-positions sender {
                amount: amount,
                start-block: burn-block-height,
                reward-debt: (/ (* amount (var-get accumulated-rewards-per-share)) u1000000000000),
                pending-rewards: u0
            })
        )

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) amount))
        (ok amount)
    )
)

;; Unstake FLOW tokens
(define-public (unstake-flow (amount uint))
    (let (
        (sender tx-sender)
        (position (unwrap! (map-get? staking-positions sender) ERR-NOT-STAKED))
        (staked-amount (get amount position))
        (start-block (get start-block position))
    )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (>= staked-amount amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= burn-block-height (+ start-block LOCK-PERIOD-BLOCKS)) ERR-LOCK-PERIOD-ACTIVE)

        ;; Update rewards before unstaking
        (unwrap-panic (ok (update-rewards)))

        (let (
            (pending (calculate-pending-rewards sender))
            (total-pending (+ (get pending-rewards position) pending))
            (new-amount (- staked-amount amount))
        )
            ;; Transfer staked tokens back
            (try! (as-contract (ft-transfer? FLOW amount tx-sender sender)))

            ;; Update or remove position
            (if (> new-amount u0)
                (map-set staking-positions sender {
                    amount: new-amount,
                    start-block: start-block,
                    reward-debt: (/ (* new-amount (var-get accumulated-rewards-per-share)) u1000000000000),
                    pending-rewards: total-pending
                })
                (map-delete staking-positions sender)
            )

            ;; Update total staked
            (var-set total-staked (- (var-get total-staked) amount))
            (ok amount)
        )
    )
)

;; Claim pending rewards
(define-public (claim-rewards)
    (let (
        (sender tx-sender)
        (position (unwrap! (map-get? staking-positions sender) ERR-NOT-STAKED))
    )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)

        ;; Update rewards
        (unwrap-panic (ok (update-rewards)))

        (let (
            (pending (calculate-pending-rewards sender))
            (total-rewards (+ (get pending-rewards position) pending))
        )
            (asserts! (> total-rewards u0) ERR-INVALID-AMOUNT)

            ;; Mint reward tokens
            (try! (ft-mint? FLOW total-rewards sender))

            ;; Update position
            (map-set staking-positions sender {
                amount: (get amount position),
                start-block: (get start-block position),
                reward-debt: (/ (* (get amount position) (var-get accumulated-rewards-per-share)) u1000000000000),
                pending-rewards: u0
            })

            ;; Update stats
            (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) total-rewards))
            (ok total-rewards)
        )
    )
)

;; Purchase H2-INDEX synthetic tokens
(define-public (buy-h2-index (flow-amount uint))
    (let (
        (sender tx-sender)
        (fee (calculate-fee flow-amount))
        (net-amount (- flow-amount fee))
        (current-index (var-get h2-composite-index))
        (index-tokens (/ (* net-amount u1000000) current-index))
    )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (> flow-amount u0) ERR-ZERO-AMOUNT)

        ;; Transfer FLOW tokens (fee goes to treasury)
        (try! (ft-transfer? FLOW flow-amount sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) net-amount))
        (var-set protocol-fees-collected (+ (var-get protocol-fees-collected) fee))

        ;; Mint H2-INDEX tokens
        (try! (ft-mint? H2-INDEX index-tokens sender))

        ;; Update user position
        (match (map-get? user-index-positions sender)
            existing
                (let (
                    (total-amount (+ (get amount existing) index-tokens))
                    (weighted-price (/
                        (+ (* (get amount existing) (get entry-price existing))
                           (* index-tokens current-index))
                        total-amount))
                )
                    (map-set user-index-positions sender {
                        amount: total-amount,
                        entry-price: weighted-price,
                        last-updated: burn-block-height
                    })
                )
            (map-set user-index-positions sender {
                amount: index-tokens,
                entry-price: current-index,
                last-updated: burn-block-height
            })
        )

        (ok index-tokens)
    )
)

;; Sell H2-INDEX synthetic tokens
(define-public (sell-h2-index (index-amount uint))
    (let (
        (sender tx-sender)
        (position (unwrap! (map-get? user-index-positions sender) ERR-INSUFFICIENT-BALANCE))
        (current-index (var-get h2-composite-index))
        (flow-value (/ (* index-amount current-index) u1000000))
        (fee (calculate-fee flow-value))
        (net-payout (- flow-value fee))
    )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (>= (get amount position) index-amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= (var-get treasury-balance) net-payout) ERR-POOL-EMPTY)

        ;; Burn H2-INDEX tokens
        (try! (ft-burn? H2-INDEX index-amount sender))

        ;; Transfer FLOW from treasury
        (try! (as-contract (ft-transfer? FLOW net-payout tx-sender sender)))
        (var-set treasury-balance (- (var-get treasury-balance) net-payout))
        (var-set protocol-fees-collected (+ (var-get protocol-fees-collected) fee))

        ;; Update user position
        (let (
            (new-amount (- (get amount position) index-amount))
        )
            (if (> new-amount u0)
                (map-set user-index-positions sender {
                    amount: new-amount,
                    entry-price: (get entry-price position),
                    last-updated: burn-block-height
                })
                (map-delete user-index-positions sender)
            )
        )

        (ok net-payout)
    )
)

;; Update index values (authorized operators only)
(define-public (update-indices (fuel-cell uint) (infrastructure uint) (adoption uint))
    (begin
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> fuel-cell u0) ERR-INVALID-PRICE)
        (asserts! (> infrastructure u0) ERR-INVALID-PRICE)
        (asserts! (> adoption u0) ERR-INVALID-PRICE)

        (var-set fuel-cell-index fuel-cell)
        (var-set infrastructure-index infrastructure)
        (var-set adoption-index adoption)
        (var-set h2-composite-index (calculate-composite-index))
        (ok (var-get h2-composite-index))
    )
)

;; Add authorized operator (owner only)
(define-public (add-operator (operator principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-operators operator true)
        (ok true)
    )
)

;; Remove authorized operator (owner only)
(define-public (remove-operator (operator principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-delete authorized-operators operator)
        (ok true)
    )
)

;; Set rewards per block (owner only)
(define-public (set-rewards-per-block (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (unwrap-panic (ok (update-rewards)))
        (var-set rewards-per-block new-rate)
        (ok new-rate)
    )
)

;; Pause/unpause protocol (owner only)
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused paused)
        (ok paused)
    )
)

;; Emergency withdraw from treasury (owner only)
(define-public (emergency-withdraw (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= amount (var-get treasury-balance)) ERR-INSUFFICIENT-BALANCE)
        (try! (as-contract (ft-transfer? FLOW amount tx-sender recipient)))
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        (ok amount)
    )
)

;; =====================
;; READ-ONLY FUNCTIONS
;; =====================

;; Get FLOW token balance
(define-read-only (get-flow-balance (account principal))
    (ft-get-balance FLOW account)
)

;; Get H2-INDEX token balance
(define-read-only (get-h2-index-balance (account principal))
    (ft-get-balance H2-INDEX account)
)

;; Get staking position
(define-read-only (get-staking-position (user principal))
    (map-get? staking-positions user)
)

;; Get user's index position
(define-read-only (get-index-position (user principal))
    (map-get? user-index-positions user)
)

;; Get pending rewards for user
(define-read-only (get-pending-rewards (user principal))
    (match (map-get? staking-positions user)
        position
            (let (
                (pending (calculate-pending-rewards user))
            )
                (+ (get pending-rewards position) pending)
            )
        u0
    )
)

;; Get current composite index
(define-read-only (get-composite-index)
    (var-get h2-composite-index)
)

;; Get all index values
(define-read-only (get-all-indices)
    {
        fuel-cell: (var-get fuel-cell-index),
        infrastructure: (var-get infrastructure-index),
        adoption: (var-get adoption-index),
        composite: (var-get h2-composite-index)
    }
)

;; Get protocol stats
(define-read-only (get-protocol-stats)
    {
        total-staked: (var-get total-staked),
        total-rewards-distributed: (var-get total-rewards-distributed),
        rewards-per-block: (var-get rewards-per-block),
        treasury-balance: (var-get treasury-balance),
        protocol-fees: (var-get protocol-fees-collected),
        is-paused: (var-get protocol-paused),
        flow-supply: (ft-get-supply FLOW),
        h2-index-supply: (ft-get-supply H2-INDEX)
    }
)

;; Get token supplies
(define-read-only (get-token-supplies)
    {
        flow-supply: (ft-get-supply FLOW),
        h2-index-supply: (ft-get-supply H2-INDEX)
    }
)

;; Check if operator is authorized
(define-read-only (is-operator (account principal))
    (or
        (is-eq account CONTRACT-OWNER)
        (default-to false (map-get? authorized-operators account))
    )
)

;; Calculate index token value in FLOW
(define-read-only (calculate-index-value (index-amount uint))
    (/ (* index-amount (var-get h2-composite-index)) u1000000)
)

;; Get unlock block for staked position
(define-read-only (get-unlock-block (user principal))
    (match (map-get? staking-positions user)
        position (some (+ (get start-block position) LOCK-PERIOD-BLOCKS))
        none
    )
)

;; Check if position is unlocked
(define-read-only (is-position-unlocked (user principal))
    (match (map-get? staking-positions user)
        position (>= burn-block-height (+ (get start-block position) LOCK-PERIOD-BLOCKS))
        false
    )
)
