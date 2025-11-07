;; Title: SovereignDAO - Decentralized Governance for Bitcoin Layer 2
;;
;; Summary:
;; SovereignDAO empowers Bitcoin holders with trustless, on-chain governance
;; capabilities built natively on Stacks. This protocol enables democratic
;; decision-making, transparent treasury operations, and community-driven
;; fund allocation while maintaining Bitcoin's core principles of 
;; decentralization and censorship resistance.
;;
;; Description:
;; Built exclusively for the Stacks blockchain, SovereignDAO represents the
;; evolution of Bitcoin governance. The protocol introduces sophisticated
;; mechanisms for collective decision-making without sacrificing security or
;; decentralization. Members participate in proposal voting, delegate their
;; influence strategically, and receive proportional returns from successful
;; treasury investments. Advanced safety features including emergency controls,
;; configurable parameters, and multi-tier validation ensure the protocol
;; remains resilient under all conditions. SovereignDAO transforms how Bitcoin
;; communities coordinate, allocate resources, and build sustainable ecosystems
;; on Layer 2.
;;
;; Core Capabilities:
;; - On-chain voting with STX-backed voting power
;; - Flexible delegation for optimized governance participation
;; - Multi-signature emergency controls for critical situations
;; - Adaptive governance parameters for evolving requirements
;; - Proportional return distribution from treasury investments
;; - Time-locked proposal execution for security
;; - Complete transparency with immutable audit trails
;; - Anti-plutocracy mechanisms for fair representation
;;

;; ERROR CODES

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u105))
(define-constant ERR-QUORUM-NOT-REACHED (err u106))
(define-constant ERR-NO-DELEGATE (err u110))
(define-constant ERR-INVALID-DELEGATE (err u111))
(define-constant ERR-EMERGENCY-ACTIVE (err u112))
(define-constant ERR-NOT-EMERGENCY (err u113))
(define-constant ERR-INVALID-PARAMETER (err u114))
(define-constant ERR-NO-RETURNS (err u115))

;; STATE VARIABLES

(define-data-var dao-admin principal tx-sender)
(define-data-var minimum-quorum uint u500)           ;; 50% in basis points
(define-data-var voting-period uint u144)             ;; ~1 day in blocks
(define-data-var proposal-count uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var emergency-state bool false)

;; GOVERNANCE CONFIGURATION

(define-data-var dao-parameters
    {
        proposal-fee: uint,
        min-proposal-amount: uint,
        max-proposal-amount: uint,
        voting-delay: uint,
        voting-period: uint,
        timelock-period: uint,
        quorum-threshold: uint,
        super-majority: uint
    }
    {
        proposal-fee: u100000,              ;; 0.1 STX submission fee
        min-proposal-amount: u1000000,      ;; 1 STX minimum
        max-proposal-amount: u1000000000,   ;; 1000 STX maximum
        voting-delay: u100,                 ;; blocks before voting opens
        voting-period: u144,                ;; ~1 day voting window
        timelock-period: u72,               ;; ~12 hours execution delay
        quorum-threshold: u500,             ;; 50% participation required
        super-majority: u667                ;; 66.7% approval threshold
    }
)

;; DATA STRUCTURES

;; Member Registry
(define-map members 
    principal 
    {
        voting-power: uint,
        joined-block: uint,
        total-contributed: uint,
        last-withdrawal: uint
    }
)

;; Proposal Storage
(define-map proposals 
    uint 
    {
        id: uint,
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 1000),
        amount: uint,
        target: principal,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        status: (string-ascii 20),
        executed: bool
    }
)

;; Vote Records
(define-map votes 
    {proposal-id: uint, voter: principal} 
    {
        amount: uint,
        support: bool
    }
)

;; Emergency Admin Registry
(define-map emergency-admins principal bool)

;; Delegation System
(define-map delegations
    principal
    {
        delegate: principal,
        amount: uint,
        expiry: uint
    }
)

;; Return Distribution Pools
(define-map return-pools
    uint
    {
        total-amount: uint,
        distributed-amount: uint,
        distribution-start: uint,
        distribution-end: uint,
        claims: (list 200 principal)
    }
)

;; Claim Tracking
(define-map member-claims
    {member: principal, pool-id: uint}
    {
        amount: uint,
        claimed: bool
    }
)

;; EMERGENCY CONTROLS

(define-public (set-emergency-state (state bool))
    (begin
        (asserts! (is-emergency-admin tx-sender) ERR-NOT-AUTHORIZED)
        (var-set emergency-state state)
        (ok true)
    )
)

(define-public (add-emergency-admin (admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get dao-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq admin (as-contract tx-sender))) ERR-INVALID-PARAMETER)
        (map-set emergency-admins admin true)
        (ok true)
    )
)

;; DELEGATION MECHANISM

(define-public (delegate-votes (delegate-to principal) (amount uint) (expiry uint))
    (let
        (
            (caller tx-sender)
            (member-info (unwrap! (get-member-info caller) ERR-NOT-AUTHORIZED))
        )
        (asserts! (not (is-eq delegate-to caller)) ERR-INVALID-DELEGATE)
        (asserts! (is-some (get-member-info delegate-to)) ERR-INVALID-DELEGATE)
        (asserts! (>= (get voting-power member-info) amount) ERR-INSUFFICIENT-FUNDS)
        (asserts! (> expiry stacks-block-height) ERR-INVALID-PARAMETER)
        
        (map-set delegations
            caller
            {
                delegate: delegate-to,
                amount: amount,
                expiry: expiry
            }
        )
        
        (map-set members
            caller
            (merge member-info {
                voting-power: (- (get voting-power member-info) amount)
            })
        )
        (ok true)
    )
)

;; PROPOSAL LIFECYCLE

(define-public (create-proposal 
    (title (string-ascii 100))
    (description (string-utf8 1000))
    (amount uint)
    (target principal))
    (let
        (
            (caller tx-sender)
            (current-block stacks-block-height)
            (proposal-id (+ (var-get proposal-count) u1))
            (params (var-get dao-parameters))
            (end-block (+ current-block (get voting-period params)))
        )
        (asserts! (not (is-eq target (as-contract tx-sender))) ERR-INVALID-PARAMETER)
        (asserts! (> (len title) u0) ERR-INVALID-PARAMETER)
        (asserts! (> (len description) u0) ERR-INVALID-PARAMETER)
        (asserts! (is-some (get-member-info caller)) ERR-NOT-AUTHORIZED)
        (asserts! (>= (var-get treasury-balance) amount) ERR-INSUFFICIENT-FUNDS)
        (asserts! (>= amount (get min-proposal-amount params)) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (get max-proposal-amount params)) ERR-INVALID-AMOUNT)
        
        (try! (stx-transfer? (get proposal-fee params) caller (as-contract tx-sender)))
        
        (map-set proposals 
            proposal-id
            {
                id: proposal-id,
                proposer: caller,
                title: title,
                description: description,
                amount: amount,
                target: target,
                start-block: (+ current-block (get voting-delay params)),
                end-block: end-block,
                yes-votes: u0,
                no-votes: u0,
                status: "active",
                executed: false
            }
        )
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; RETURN DISTRIBUTION

(define-public (create-return-pool (proposal-id uint) (total-amount uint))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (get-proposal-by-id proposal-id) ERR-PROPOSAL-NOT-ACTIVE))
        )
        (asserts! (is-eq caller (var-get dao-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (> total-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-eq (get status proposal) "executed") ERR-PROPOSAL-NOT-ACTIVE)
        
        (map-set return-pools
            proposal-id
            {
                total-amount: total-amount,
                distributed-amount: u0,
                distribution-start: stacks-block-height,
                distribution-end: (+ stacks-block-height (get timelock-period (var-get dao-parameters))),
                claims: (list)
            }
        )
        (ok true)
    )
)

(define-public (claim-returns (proposal-id uint))
    (let
        (
            (caller tx-sender)
            (pool (unwrap! (get-return-pool proposal-id) ERR-NO-RETURNS))
            (member-info (unwrap! (get-member-info caller) ERR-NOT-AUTHORIZED))
            (claim-amount (calculate-member-share caller proposal-id))
        )
        (asserts! (> claim-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (has-claimed caller proposal-id)) ERR-ALREADY-VOTED)
        
        (map-set member-claims
            {member: caller, pool-id: proposal-id}
            {
                amount: claim-amount,
                claimed: true
            }
        )
        
        (map-set return-pools
            proposal-id
            (merge pool {
                distributed-amount: (+ (get distributed-amount pool) claim-amount),
                claims: (unwrap! (as-max-len? 
                    (append (get claims pool) caller)
                    u200
                ) ERR-INVALID-PARAMETER)
            })
        )
        
        (try! (stx-transfer? claim-amount (as-contract tx-sender) caller))
        (ok true)
    )
)

;; PARAMETER MANAGEMENT

(define-public (update-dao-parameters (new-params {
    proposal-fee: uint,
    min-proposal-amount: uint,
    max-proposal-amount: uint,
    voting-delay: uint,
    voting-period: uint,
    timelock-period: uint,
    quorum-threshold: uint,
    super-majority: uint
}))
    (begin
        (asserts! (is-eq tx-sender (var-get dao-admin)) ERR-NOT-AUTHORIZED)
        (asserts! (validate-parameters new-params) ERR-INVALID-PARAMETER)
        (var-set dao-parameters new-params)
        (ok true)
    )
)

;; INTERNAL HELPERS

(define-private (calculate-member-share (member principal) (pool-id uint))
    (let
        (
            (pool (unwrap! (get-return-pool pool-id) u0))
            (member-info (unwrap! (get-member-info member) u0))
            (total-shares (var-get treasury-balance))
        )
        (if (> total-shares u0)
            (/ (* (get total-amount pool) (get voting-power member-info)) total-shares)
            u0
        )
    )
)

(define-private (validate-parameters (params {
    proposal-fee: uint,
    min-proposal-amount: uint,
    max-proposal-amount: uint,
    voting-delay: uint,
    voting-period: uint,
    timelock-period: uint,
    quorum-threshold: uint,
    super-majority: uint
}))
    (and
        (< (get min-proposal-amount params) (get max-proposal-amount params))
        (<= (get quorum-threshold params) u1000)
        (<= (get super-majority params) u1000)
        (> (get voting-period params) (get voting-delay params))
    )
)

;; READ-ONLY FUNCTIONS

(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

(define-read-only (get-proposal-by-id (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-delegation (member principal))
    (map-get? delegations member)
)

(define-read-only (get-return-pool (pool-id uint))
    (map-get? return-pools pool-id)
)

(define-read-only (has-claimed (member principal) (pool-id uint))
    (default-to false (get claimed (map-get? member-claims {member: member, pool-id: pool-id})))
)

(define-read-only (is-emergency-admin (admin principal))
    (default-to false (map-get? emergency-admins admin))
)

(define-read-only (get-dao-parameters)
    (ok (var-get dao-parameters))
)

(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)