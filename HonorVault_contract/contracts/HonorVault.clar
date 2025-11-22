;; title: HonorVault
;; version: 1.0.0
;; summary: Merit-based voting contract for industry honors and professional achievement recognition
;; description: A smart contract that enables nomination pools and community winner selection for professional achievements

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-pool-closed (err u104))
(define-constant err-pool-not-closed (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-invalid-nominee (err u107))
(define-constant err-pool-active (err u108))

;; data vars
(define-data-var pool-nonce uint u0)

;; data maps

;; Nomination pools - tracks different honor categories
(define-map nomination-pools
    { pool-id: uint }
    {
        name: (string-ascii 100),
        description: (string-utf8 500),
        creator: principal,
        created-at: uint,
        voting-end-block: uint,
        is-active: bool,
        total-votes: uint,
        winner: (optional principal)
    }
)

;; Nominees in each pool
(define-map pool-nominees
    { pool-id: uint, nominee: principal }
    {
        name: (string-utf8 100),
        description: (string-utf8 500),
        nominated-by: principal,
        nominated-at: uint,
        vote-count: uint
    }
)

;; Track votes to prevent double voting
(define-map votes
    { pool-id: uint, voter: principal }
    { nominee: principal, voted-at: uint }
)

;; Track which pools a nominee is in
(define-map nominee-pools
    { nominee: principal, pool-id: uint }
    { exists: bool }
)

;; public functions

;; Create a new nomination pool
(define-public (create-nomination-pool (name (string-ascii 100)) (description (string-utf8 500)) (voting-duration uint))
    (let
        (
            (pool-id (var-get pool-nonce))
            (end-block (+ stacks-block-height voting-duration))
        )
        (asserts! (> voting-duration u0) err-owner-only)
        (map-set nomination-pools
            { pool-id: pool-id }
            {
                name: name,
                description: description,
                creator: tx-sender,
                created-at: stacks-block-height,
                voting-end-block: end-block,
                is-active: true,
                total-votes: u0,
                winner: none
            }
        )
        (var-set pool-nonce (+ pool-id u1))
        (ok pool-id)
    )
)

;; Nominate a candidate for a specific pool
(define-public (nominate-candidate
    (pool-id uint)
    (nominee principal)
    (nominee-name (string-utf8 100))
    (nominee-description (string-utf8 500)))
    (let
        (
            (pool (unwrap! (map-get? nomination-pools { pool-id: pool-id }) err-not-found))
        )
        ;; Check pool is active
        (asserts! (get is-active pool) err-pool-closed)
        (asserts! (< stacks-block-height (get voting-end-block pool)) err-pool-closed)

        ;; Check nominee doesn't already exist in this pool
        (asserts! (is-none (map-get? pool-nominees { pool-id: pool-id, nominee: nominee })) err-already-exists)

        ;; Add nominee to pool
        (map-set pool-nominees
            { pool-id: pool-id, nominee: nominee }
            {
                name: nominee-name,
                description: nominee-description,
                nominated-by: tx-sender,
                nominated-at: stacks-block-height,
                vote-count: u0
            }
        )

        ;; Track pool for nominee
        (map-set nominee-pools
            { nominee: nominee, pool-id: pool-id }
            { exists: true }
        )

        (ok true)
    )
)

;; Vote for a nominee in a pool
(define-public (vote-for-nominee (pool-id uint) (nominee principal))
    (let
        (
            (pool (unwrap! (map-get? nomination-pools { pool-id: pool-id }) err-not-found))
            (nominee-data (unwrap! (map-get? pool-nominees { pool-id: pool-id, nominee: nominee }) err-invalid-nominee))
        )
        ;; Check pool is active and voting period is valid
        (asserts! (get is-active pool) err-pool-closed)
        (asserts! (< stacks-block-height (get voting-end-block pool)) err-pool-closed)

        ;; Check voter hasn't already voted in this pool
        (asserts! (is-none (map-get? votes { pool-id: pool-id, voter: tx-sender })) err-already-voted)

        ;; Record vote
        (map-set votes
            { pool-id: pool-id, voter: tx-sender }
            { nominee: nominee, voted-at: stacks-block-height }
        )

        ;; Increment nominee vote count
        (map-set pool-nominees
            { pool-id: pool-id, nominee: nominee }
            (merge nominee-data { vote-count: (+ (get vote-count nominee-data) u1) })
        )

        ;; Increment total votes in pool
        (map-set nomination-pools
            { pool-id: pool-id }
            (merge pool { total-votes: (+ (get total-votes pool) u1) })
        )

        (ok true)
    )
)

;; Close a pool and determine winner (can only be called by pool creator after voting period)
(define-public (close-pool (pool-id uint) (winner principal))
    (let
        (
            (pool (unwrap! (map-get? nomination-pools { pool-id: pool-id }) err-not-found))
            (nominee-data (unwrap! (map-get? pool-nominees { pool-id: pool-id, nominee: winner }) err-invalid-nominee))
        )
        ;; Check caller is pool creator
        (asserts! (is-eq tx-sender (get creator pool)) err-unauthorized)

        ;; Check pool is active
        (asserts! (get is-active pool) err-pool-closed)

        ;; Check voting period has ended
        (asserts! (>= stacks-block-height (get voting-end-block pool)) err-pool-active)

        ;; Set winner and close pool
        (map-set nomination-pools
            { pool-id: pool-id }
            (merge pool {
                is-active: false,
                winner: (some winner)
            })
        )

        (ok true)
    )
)

;; Deactivate a pool (only creator before voting ends, or contract owner)
(define-public (deactivate-pool (pool-id uint))
    (let
        (
            (pool (unwrap! (map-get? nomination-pools { pool-id: pool-id }) err-not-found))
        )
        ;; Check caller is pool creator or contract owner
        (asserts! (or
            (is-eq tx-sender (get creator pool))
            (is-eq tx-sender contract-owner)
        ) err-unauthorized)

        ;; Check pool is active
        (asserts! (get is-active pool) err-pool-closed)

        ;; Deactivate pool
        (map-set nomination-pools
            { pool-id: pool-id }
            (merge pool { is-active: false })
        )

        (ok true)
    )
)

;; read only functions

;; Get nomination pool details
(define-read-only (get-nomination-pool (pool-id uint))
    (ok (map-get? nomination-pools { pool-id: pool-id }))
)

;; Get nominee details
(define-read-only (get-nominee (pool-id uint) (nominee principal))
    (ok (map-get? pool-nominees { pool-id: pool-id, nominee: nominee }))
)

;; Get vote details
(define-read-only (get-vote (pool-id uint) (voter principal))
    (ok (map-get? votes { pool-id: pool-id, voter: voter }))
)

;; Check if user has voted in a pool
(define-read-only (has-voted (pool-id uint) (voter principal))
    (ok (is-some (map-get? votes { pool-id: pool-id, voter: voter })))
)

;; Check if nominee is in pool
(define-read-only (is-nominee-in-pool (pool-id uint) (nominee principal))
    (ok (is-some (map-get? pool-nominees { pool-id: pool-id, nominee: nominee })))
)

;; Get current pool nonce (next pool ID)
(define-read-only (get-pool-nonce)
    (ok (var-get pool-nonce))
)

;; Get pool winner
(define-read-only (get-pool-winner (pool-id uint))
    (let
        (
            (pool (unwrap! (map-get? nomination-pools { pool-id: pool-id }) err-not-found))
        )
        (ok (get winner pool))
    )
)

;; Check if pool is active and accepting votes
(define-read-only (is-pool-active (pool-id uint))
    (let
        (
            (pool (unwrap! (map-get? nomination-pools { pool-id: pool-id }) err-not-found))
        )
        (ok (and
            (get is-active pool)
            (< stacks-block-height (get voting-end-block pool))
        ))
    )
)
