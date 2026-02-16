;; title: CarbonChain
;; version: 1.0.0
;; summary: Carbon policy voting platform for greenhouse reduction strategies
;; description: A decentralized governance platform for environmental action prioritization
;;              using oracle-fed emission data and participatory voting mechanisms

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-voting-active (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-proposal (err u106))
(define-constant err-oracle-not-authorized (err u107))
(define-constant err-invalid-data (err u108))

;; Voting duration in blocks (~144 blocks per day on Stacks)
(define-constant voting-period u1008) ;; ~7 days

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var total-carbon-credits uint u0)

;; data maps
;;

;; Oracle authorization
(define-map authorized-oracles principal bool)

;; Emission data from oracles
(define-map emission-data
    { region: (string-ascii 50), timestamp: uint }
    {
        co2-level: uint,
        oracle: principal,
        verified: bool
    }
)

;; Proposals for carbon reduction policies
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-utf8 100),
        description: (string-utf8 500),
        proposer: principal,
        target-reduction: uint, ;; percentage reduction target
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        active: bool
    }
)

;; Vote records
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; User voting power based on participation
(define-map voting-power
    { user: principal }
    { power: uint, carbon-credits: uint }
)

;; Regional carbon footprint tracking
(define-map regional-footprint
    { region: (string-ascii 50) }
    {
        current-emissions: uint,
        reduction-target: uint,
        last-update: uint
    }
)

;; public functions
;;

;; Oracle Management
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-oracles oracle true))
    )
)

(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-oracles oracle))
    )
)

;; Oracle submits emission data
(define-public (submit-emission-data
    (region (string-ascii 50))
    (co2-level uint)
    (timestamp uint))
    (begin
        (asserts! (default-to false (map-get? authorized-oracles tx-sender)) err-oracle-not-authorized)
        (asserts! (> co2-level u0) err-invalid-data)
        (map-set emission-data
            { region: region, timestamp: timestamp }
            {
                co2-level: co2-level,
                oracle: tx-sender,
                verified: true
            }
        )
        ;; Update regional footprint
        (map-set regional-footprint
            { region: region }
            {
                current-emissions: co2-level,
                reduction-target: u0,
                last-update: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Create a new carbon reduction proposal
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
    (target-reduction uint))
    (let
        (
            (proposal-id (var-get proposal-nonce))
        )
        (asserts! (and (> target-reduction u0) (<= target-reduction u100)) err-invalid-proposal)
        (map-set proposals
            { proposal-id: proposal-id }
            {
                title: title,
                description: description,
                proposer: tx-sender,
                target-reduction: target-reduction,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height voting-period),
                yes-votes: u0,
                no-votes: u0,
                executed: false,
                active: true
            }
        )
        ;; Initialize proposer voting power if not exists
        (if (is-none (map-get? voting-power { user: tx-sender }))
            (map-set voting-power
                { user: tx-sender }
                { power: u1, carbon-credits: u0 }
            )
            true
        )
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Cast vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-yes bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (voter-power (default-to { power: u1, carbon-credits: u0 }
                (map-get? voting-power { user: tx-sender })))
            (vote-weight (get power voter-power))
        )
        ;; Check if proposal is active and voting period is open
        (asserts! (get active proposal) err-voting-closed)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-voting-closed)

        ;; Check if user hasn't voted yet
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
            err-already-voted)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-yes, weight: vote-weight }
        )

        ;; Update proposal vote counts
        (if vote-yes
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { yes-votes: (+ (get yes-votes proposal) vote-weight) })
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { no-votes: (+ (get no-votes proposal) vote-weight) })
            )
        )

        ;; Increase voter's power for participation
        (map-set voting-power
            { user: tx-sender }
            {
                power: (+ vote-weight u1),
                carbon-credits: (get carbon-credits voter-power)
            }
        )

        (ok true)
    )
)

;; Execute a proposal that has passed
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) err-voting-active)
        (asserts! (get active proposal) err-voting-closed)
        (asserts! (not (get executed proposal)) err-voting-closed)

        ;; Check if proposal passed (yes votes > no votes)
        (asserts! (> (get yes-votes proposal) (get no-votes proposal)) err-invalid-proposal)

        ;; Mark as executed
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { executed: true, active: false })
        )

        ;; Award carbon credits to proposer
        (let
            (
                (proposer-power (default-to { power: u1, carbon-credits: u0 }
                    (map-get? voting-power { user: (get proposer proposal) })))
            )
            (map-set voting-power
                { user: (get proposer proposal) }
                {
                    power: (get power proposer-power),
                    carbon-credits: (+ (get carbon-credits proposer-power) u10)
                }
            )
        )

        (ok true)
    )
)

;; Close a proposal without execution
(define-public (close-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get proposer proposal)))
            err-unauthorized)
        (asserts! (> stacks-block-height (get end-block proposal)) err-voting-active)

        (ok (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { active: false })
        ))
    )
)

;; Award carbon credits for environmental actions
(define-public (award-carbon-credits (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let
            (
                (user-power (default-to { power: u1, carbon-credits: u0 }
                    (map-get? voting-power { user: recipient })))
            )
            (map-set voting-power
                { user: recipient }
                {
                    power: (get power user-power),
                    carbon-credits: (+ (get carbon-credits user-power) amount)
                }
            )
            (var-set total-carbon-credits (+ (var-get total-carbon-credits) amount))
            (ok true)
        )
    )
)

;; read only functions
;;

(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals { proposal-id: proposal-id }))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-voting-power (user principal))
    (ok (map-get? voting-power { user: user }))
)

(define-read-only (get-emission-data (region (string-ascii 50)) (timestamp uint))
    (ok (map-get? emission-data { region: region, timestamp: timestamp }))
)

(define-read-only (get-regional-footprint (region (string-ascii 50)))
    (ok (map-get? regional-footprint { region: region }))
)

(define-read-only (is-oracle-authorized (oracle principal))
    (ok (default-to false (map-get? authorized-oracles oracle)))
)

(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

(define-read-only (get-total-carbon-credits)
    (ok (var-get total-carbon-credits))
)

(define-read-only (get-proposal-result (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (ok {
            passed: (> (get yes-votes proposal) (get no-votes proposal)),
            yes-votes: (get yes-votes proposal),
            no-votes: (get no-votes proposal),
            executed: (get executed proposal),
            active: (get active proposal)
        })
        err-not-found
    )
)

;; private functions
;;
