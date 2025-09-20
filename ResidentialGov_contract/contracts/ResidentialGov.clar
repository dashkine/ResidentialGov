
;; title: ResidentialGov
;; version: 1.0.0
;; summary: Digital democracy platform for apartment complex governance and tenant decisions
;; description: A comprehensive smart contract enabling apartment tenants to participate in
;;              governance through proposals, voting, and collective decision-making

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_TENANT (err u101))
(define-constant ERR_ALREADY_REGISTERED (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_VOTING_PERIOD_ENDED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u106))
(define-constant ERR_INSUFFICIENT_VOTES (err u107))
(define-constant ERR_INVALID_UNIT (err u108))

;; Voting period in blocks (approximately 7 days assuming 10-minute blocks)
(define-constant VOTING_PERIOD u1008)
;; Minimum quorum percentage (30%)
(define-constant MIN_QUORUM u30)

;; data vars
(define-data-var next-proposal-id uint u1)
(define-data-var total-tenants uint u0)
(define-data-var complex-name (string-ascii 64) "")

;; data maps
;; Track registered tenants with their unit information
(define-map tenants
  principal
  {
    unit-number: (string-ascii 10),
    registration-block: uint,
    is-active: bool
  }
)

;; Track unit ownership to prevent duplicate registrations
(define-map units (string-ascii 10) principal)

;; Store proposals
(define-map proposals
  uint
  {
    title: (string-ascii 64),
    description: (string-ascii 500),
    proposer: principal,
    created-at: uint,
    voting-ends-at: uint,
    yes-votes: uint,
    no-votes: uint,
    status: (string-ascii 20),
    proposal-type: (string-ascii 20)
  }
)

;; Track votes to prevent double voting
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; public functions

;; Initialize the complex (only contract owner)
(define-public (initialize-complex (name (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set complex-name name)
    (ok true)
  )
)

;; Register a new tenant
(define-public (register-tenant (unit-number (string-ascii 10)))
  (let
    (
      (existing-tenant (map-get? tenants tx-sender))
      (existing-unit (map-get? units unit-number))
    )
    (asserts! (is-none existing-tenant) ERR_ALREADY_REGISTERED)
    (asserts! (is-none existing-unit) ERR_INVALID_UNIT)
    (map-set tenants tx-sender {
      unit-number: unit-number,
      registration-block: block-height,
      is-active: true
    })
    (map-set units unit-number tx-sender)
    (var-set total-tenants (+ (var-get total-tenants) u1))
    (ok true)
  )
)

;; Deactivate a tenant (only contract owner for now)
(define-public (deactivate-tenant (tenant principal))
  (let
    (
      (tenant-info (unwrap! (map-get? tenants tenant) ERR_NOT_TENANT))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set tenants tenant (merge tenant-info { is-active: false }))
    (var-set total-tenants (- (var-get total-tenants) u1))
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 64))
  (description (string-ascii 500))
  (proposal-type (string-ascii 20))
)
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (tenant-info (unwrap! (map-get? tenants tx-sender) ERR_NOT_TENANT))
    )
    (asserts! (get is-active tenant-info) ERR_NOT_TENANT)
    (map-set proposals proposal-id {
      title: title,
      description: description,
      proposer: tx-sender,
      created-at: block-height,
      voting-ends-at: (+ block-height VOTING_PERIOD),
      yes-votes: u0,
      no-votes: u0,
      status: "active",
      proposal-type: proposal-type
    })
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (tenant-info (unwrap! (map-get? tenants tx-sender) ERR_NOT_TENANT))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (get is-active tenant-info) ERR_NOT_TENANT)
    (asserts! (is-eq (get status proposal) "active") ERR_PROPOSAL_NOT_ACTIVE)
    (asserts! (<= block-height (get voting-ends-at proposal)) ERR_VOTING_PERIOD_ENDED)
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-yes, voted-at: block-height }
    )

    ;; Update proposal vote counts
    (if vote-yes
      (map-set proposals proposal-id
        (merge proposal { yes-votes: (+ (get yes-votes proposal) u1) }))
      (map-set proposals proposal-id
        (merge proposal { no-votes: (+ (get no-votes proposal) u1) }))
    )
    (ok true)
  )
)

;; Finalize a proposal (can be called by anyone after voting period ends)
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (total-tenant-count (var-get total-tenants))
      (quorum-met (>= (* total-votes u100) (* total-tenant-count MIN_QUORUM)))
      (proposal-passed (and quorum-met (> (get yes-votes proposal) (get no-votes proposal))))
    )
    (asserts! (is-eq (get status proposal) "active") ERR_PROPOSAL_NOT_ACTIVE)
    (asserts! (> block-height (get voting-ends-at proposal)) ERR_VOTING_PERIOD_ENDED)

    (if proposal-passed
      (map-set proposals proposal-id (merge proposal { status: "passed" }))
      (if quorum-met
        (map-set proposals proposal-id (merge proposal { status: "rejected" }))
        (map-set proposals proposal-id (merge proposal { status: "failed-quorum" }))
      )
    )
    (ok proposal-passed)
  )
)

;; read only functions

;; Get tenant information
(define-read-only (get-tenant-info (tenant principal))
  (map-get? tenants tenant)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if an address is a registered and active tenant
(define-read-only (is-active-tenant (tenant principal))
  (match (map-get? tenants tenant)
    tenant-info (get is-active tenant-info)
    false
  )
)

;; Get total number of active tenants
(define-read-only (get-total-tenants)
  (var-get total-tenants)
)

;; Get complex name
(define-read-only (get-complex-name)
  (var-get complex-name)
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Calculate proposal results
(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (let
      (
        (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        (total-tenant-count (var-get total-tenants))
        (participation-rate (if (> total-tenant-count u0)
                            (/ (* total-votes u100) total-tenant-count)
                            u0))
        (quorum-met (>= participation-rate MIN_QUORUM))
      )
      (some {
        yes-votes: (get yes-votes proposal),
        no-votes: (get no-votes proposal),
        total-votes: total-votes,
        participation-rate: participation-rate,
        quorum-met: quorum-met,
        status: (get status proposal)
      })
    )
    none
  )
)

;; private functions

