;; Decentralized Agricultural Cooperative Smart Contract
;; A comprehensive blockchain-based system for managing collaborative urban farming initiatives
;; Enables members to pool resources, create and fund farming projects, track contributions,
;; distribute profits based on investment ratios, and participate in democratic governance through proposals and voting

;; Error handling constants with ERR prefix in kebab-case format
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1))
(define-constant ERR-MEMBER-NOT-FOUND (err u2))
(define-constant ERR-MEMBER-ALREADY-EXISTS (err u3))
(define-constant ERR-INSUFFICIENT-FUNDS (err u4))
(define-constant ERR-INVALID-AMOUNT (err u5))
(define-constant ERR-PROJECT-NOT-FOUND (err u6))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u7))
(define-constant ERR-PROJECT-NOT-ACTIVE (err u8))
(define-constant ERR-INVALID-SHARE-PERCENTAGE (err u9))
(define-constant ERR-WITHDRAWAL-NOT-ALLOWED (err u10))
(define-constant ERR-VOTING-PERIOD-ENDED (err u11))
(define-constant ERR-ALREADY-VOTED (err u12))
(define-constant ERR-MINIMUM-MEMBERS-NOT-MET (err u13))
(define-constant ERR-INVALID-INPUT (err u14))
(define-constant ERR-INVALID-STRING-LENGTH (err u15))

;; System configuration constants in kebab-case
(define-constant contract-deployer-principal tx-sender)
(define-constant minimum-cooperative-members u3)
(define-constant maximum-individual-share-percentage u40)
(define-constant voting-period-in-blocks u1008)
(define-constant maximum-project-duration-in-blocks u52560)
(define-constant maximum-uint-value u340282366920938463463374607431768211455)

;; Data mapping for member profile information including equity and engagement metrics
(define-map member-profiles
  principal
  {
    equity-shares: uint,
    total-contributed-amount: uint,
    membership-start-date: uint,
    member-active-status: bool
  }
)

;; Data mapping for farming project details including funding goals and performance metrics
(define-map farming-projects
  uint
  {
    project-title: (string-ascii 50),
    project-description: (string-ascii 200),
    required-investment-amount: uint,
    collected-investment-amount: uint,
    projected-return-amount: uint,
    project-current-status: (string-ascii 20),
    project-initialization-date: uint,
    project-completion-target-date: uint,
    project-lead-manager: principal
  }
)

;; Data mapping to track accumulated revenue and distribution history for each project
(define-map project-revenue-tracking
  uint
  {
    accumulated-total-revenue: uint,
    amount-already-distributed: uint,
    most-recent-distribution-date: uint
  }
)

;; Data mapping to record individual member investments in specific farming projects
(define-map member-project-investments
  { project-identifier: uint, contributing-member: principal }
  {
    investment-amount: uint,
    investment-timestamp: uint
  }
)

;; Data mapping to manage governance proposals and voting outcomes
(define-map governance-proposals
  uint
  {
    proposal-creator: principal,
    proposal-subject-title: (string-ascii 100),
    proposal-detailed-description: (string-ascii 300),
    proposal-category-type: (string-ascii 30),
    target-member-principal: (optional principal),
    proposal-monetary-amount: (optional uint),
    accumulated-affirmative-votes: uint,
    accumulated-negative-votes: uint,
    proposal-voting-deadline-block: uint,
    proposal-execution-status: bool
  }
)

;; Data mapping to prevent duplicate voting and track member voting preferences
(define-map voting-registry
  { proposal-identifier: uint, voting-member: principal }
  { member-voted-flag: bool, member-vote-direction: (string-ascii 10) }
)

;; Global state variables tracking cooperative-wide metrics and counters
(define-data-var upcoming-project-identifier uint u1)
(define-data-var upcoming-proposal-identifier uint u1)
(define-data-var current-total-active-members uint u0)
(define-data-var current-total-equity-shares uint u0)
(define-data-var cooperative-treasury-balance uint u0)

;; Helper function to validate string length constraints for project and proposal fields
(define-private (validate-string-within-length-bounds (input-string (string-ascii 300)) (minimum-length uint) (maximum-length uint))
  (let ((string-character-count (len input-string)))
    (and (>= string-character-count minimum-length) (<= string-character-count maximum-length))
  )
)

;; Helper function to validate project name follows naming constraints
(define-private (is-project-title-valid (project-title-input (string-ascii 50)))
  (validate-string-within-length-bounds project-title-input u1 u50)
)

;; Helper function to validate project description meets minimum and maximum requirements
(define-private (is-project-description-valid (project-description-input (string-ascii 200)))
  (validate-string-within-length-bounds project-description-input u1 u200)
)

;; Helper function to validate proposal title formatting and length
(define-private (is-proposal-title-valid (proposal-title-input (string-ascii 100)))
  (validate-string-within-length-bounds proposal-title-input u1 u100)
)

;; Helper function to validate proposal description meets formatting requirements
(define-private (is-proposal-description-valid (proposal-description-input (string-ascii 300)))
  (validate-string-within-length-bounds proposal-description-input u1 u300)
)

;; Helper function to ensure proposal type is one of the allowed governance categories
(define-private (is-proposal-type-supported (proposal-type-value (string-ascii 30)))
  (or (is-eq proposal-type-value "ADD_MEMBER")
      (is-eq proposal-type-value "REMOVE_MEMBER")
      (is-eq proposal-type-value "FUND_ALLOCATION")
      (is-eq proposal-type-value "POLICY_CHANGE")
      (is-eq proposal-type-value "OTHER"))
)

;; Helper function to validate that proposal target field is present when required by proposal type
(define-private (is-proposal-target-valid (proposal-type-input (string-ascii 30)) (optional-target (optional principal)))
  (if (or (is-eq proposal-type-input "ADD_MEMBER") (is-eq proposal-type-input "REMOVE_MEMBER"))
    (is-some optional-target)
    true
  )
)

;; Helper function to verify monetary amount is provided for fund allocation proposals
(define-private (is-proposal-monetary-amount-valid (proposal-type-input (string-ascii 30)) (optional-amount (optional uint)))
  (if (is-eq proposal-type-input "FUND_ALLOCATION")
    (match optional-amount
      amount-value (> amount-value u0)
      false
    )
    true
  )
)

;; Public function to enroll a new member in the cooperative with initial equity stake
;; Validates member uniqueness, share percentage limits, and updates cooperative membership totals
(define-public (enroll-member-in-cooperative (new-member-principal principal) (initial-equity-shares uint))
  (let (
    (member-already-exists (map-get? member-profiles new-member-principal))
    (existing-total-shares (var-get current-total-equity-shares))
    (updated-total-shares (+ existing-total-shares initial-equity-shares))
    (new-member-share-percentage (/ (* initial-equity-shares u100) updated-total-shares))
  )
    (asserts! (is-none member-already-exists) ERR-MEMBER-ALREADY-EXISTS)
    (asserts! (<= new-member-share-percentage maximum-individual-share-percentage) ERR-INVALID-SHARE-PERCENTAGE)
    (asserts! (> initial-equity-shares u0) ERR-INVALID-AMOUNT)
    
    (map-set member-profiles new-member-principal {
      equity-shares: initial-equity-shares,
      total-contributed-amount: u0,
      membership-start-date: block-height,
      member-active-status: true
    })
    
    (var-set current-total-active-members (+ (var-get current-total-active-members) u1))
    (var-set current-total-equity-shares updated-total-shares)
    
    (ok true)
  )
)

;; Public function to deactivate member participation in the cooperative
;; Only callable by contract owner, maintains minimum member threshold, and updates share accounting
(define-public (deactivate-member-from-cooperative (member-to-deactivate principal))
  (let (
    (member-profile-data (unwrap! (map-get? member-profiles member-to-deactivate) ERR-MEMBER-NOT-FOUND))
    (member-equity-shares (get equity-shares member-profile-data))
    (current-active-member-count (var-get current-total-active-members))
    (existing-total-shares (var-get current-total-equity-shares))
  )
    (asserts! (is-eq tx-sender contract-deployer-principal) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get member-active-status member-profile-data) ERR-MEMBER-NOT-FOUND)
    (asserts! (> current-active-member-count minimum-cooperative-members) ERR-MINIMUM-MEMBERS-NOT-MET)
    (asserts! (>= existing-total-shares member-equity-shares) ERR-INVALID-AMOUNT)
    
    (map-set member-profiles member-to-deactivate 
      {
        equity-shares: (get equity-shares member-profile-data),
        total-contributed-amount: (get total-contributed-amount member-profile-data),
        membership-start-date: (get membership-start-date member-profile-data),
        member-active-status: false
      }
    )
    
    (var-set current-total-active-members (- current-active-member-count u1))
    (var-set current-total-equity-shares (- existing-total-shares member-equity-shares))
    
    (ok true)
  )
)

;; Public function to initiate a new farming project with specified investment targets
;; Validates member authorization, parameter constraints, and initializes project revenue tracking
(define-public (initiate-new-farming-project 
  (project-title-input (string-ascii 50))
  (project-description-input (string-ascii 200))
  (investment-target-amount uint)
  (projected-return-amount-input uint)
  (project-duration-in-blocks uint)
)
  (let (
    (project-id-assignment (var-get upcoming-project-identifier))
    (caller-member-profile (unwrap! (map-get? member-profiles tx-sender) ERR-MEMBER-NOT-FOUND))
    (project-completion-timestamp (+ block-height project-duration-in-blocks))
  )
    (asserts! (get member-active-status caller-member-profile) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-project-title-valid project-title-input) ERR-INVALID-STRING-LENGTH)
    (asserts! (is-project-description-valid project-description-input) ERR-INVALID-STRING-LENGTH)
    (asserts! (> investment-target-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= projected-return-amount-input u0) ERR-INVALID-AMOUNT)
    (asserts! (and (> project-duration-in-blocks u0) (<= project-duration-in-blocks maximum-project-duration-in-blocks)) ERR-INVALID-INPUT)
    (asserts! (<= project-duration-in-blocks (- maximum-uint-value block-height)) ERR-INVALID-INPUT)
    
    (map-set farming-projects project-id-assignment {
      project-title: project-title-input,
      project-description: project-description-input,
      required-investment-amount: investment-target-amount,
      collected-investment-amount: u0,
      projected-return-amount: projected-return-amount-input,
      project-current-status: "FUNDING",
      project-initialization-date: block-height,
      project-completion-target-date: project-completion-timestamp,
      project-lead-manager: tx-sender
    })
    
    (map-set project-revenue-tracking project-id-assignment {
      accumulated-total-revenue: u0,
      amount-already-distributed: u0,
      most-recent-distribution-date: u0
    })
    
    (var-set upcoming-project-identifier (+ project-id-assignment u1))
    
    (ok project-id-assignment)
  )
)

;; Public function to allow members to contribute funds toward project investment goals
;; Records individual contributions, updates project funding status, and manages cooperative treasury
(define-public (contribute-funds-to-farming-project (project-id-input uint) (contribution-amount uint))
  (let (
    (project-data (unwrap! (map-get? farming-projects project-id-input) ERR-PROJECT-NOT-FOUND))
    (contributor-member-profile (unwrap! (map-get? member-profiles tx-sender) ERR-MEMBER-NOT-FOUND))
    (current-collected-amount (get collected-investment-amount project-data))
    (target-investment-requirement (get required-investment-amount project-data))
    (updated-collected-amount (+ current-collected-amount contribution-amount))
    (current-treasury-balance (var-get cooperative-treasury-balance))
    (member-current-total-contribution (get total-contributed-amount contributor-member-profile))
  )
    (asserts! (get member-active-status contributor-member-profile) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get project-current-status project-data) "FUNDING") ERR-PROJECT-NOT-ACTIVE)
    (asserts! (> contribution-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= updated-collected-amount target-investment-requirement) ERR-INVALID-AMOUNT)
    (asserts! (<= contribution-amount (- maximum-uint-value current-treasury-balance)) ERR-INVALID-AMOUNT)
    (asserts! (<= contribution-amount (- maximum-uint-value member-current-total-contribution)) ERR-INVALID-AMOUNT)
    
    (map-set member-project-investments 
      { project-identifier: project-id-input, contributing-member: tx-sender }
      {
        investment-amount: contribution-amount,
        investment-timestamp: block-height
      }
    )
    
    (map-set farming-projects project-id-input 
      {
        project-title: (get project-title project-data),
        project-description: (get project-description project-data),
        required-investment-amount: (get required-investment-amount project-data),
        collected-investment-amount: updated-collected-amount,
        projected-return-amount: (get projected-return-amount project-data),
        project-current-status: (if (is-eq updated-collected-amount target-investment-requirement) "ACTIVE" "FUNDING"),
        project-initialization-date: (get project-initialization-date project-data),
        project-completion-target-date: (get project-completion-target-date project-data),
        project-lead-manager: (get project-lead-manager project-data)
      }
    )
    
    (map-set member-profiles tx-sender 
      {
        equity-shares: (get equity-shares contributor-member-profile),
        total-contributed-amount: (+ member-current-total-contribution contribution-amount),
        membership-start-date: (get membership-start-date contributor-member-profile),
        member-active-status: (get member-active-status contributor-member-profile)
      }
    )
    
    (var-set cooperative-treasury-balance (+ current-treasury-balance contribution-amount))
    
    (ok true)
  )
)

;; Public function for project managers to report revenue from farming operations
;; Updates revenue accumulation and adds funds to cooperative treasury
(define-public (record-farming-project-revenue (project-id-input uint) (revenue-amount-received uint))
  (let (
    (project-data (unwrap! (map-get? farming-projects project-id-input) ERR-PROJECT-NOT-FOUND))
    (revenue-tracking-data (unwrap! (map-get? project-revenue-tracking project-id-input) ERR-PROJECT-NOT-FOUND))
    (current-treasury-balance (var-get cooperative-treasury-balance))
    (existing-accumulated-revenue (get accumulated-total-revenue revenue-tracking-data))
  )
    (asserts! (is-eq tx-sender (get project-lead-manager project-data)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get project-current-status project-data) "ACTIVE") ERR-PROJECT-NOT-ACTIVE)
    (asserts! (> revenue-amount-received u0) ERR-INVALID-AMOUNT)
    (asserts! (<= revenue-amount-received (- maximum-uint-value current-treasury-balance)) ERR-INVALID-AMOUNT)
    (asserts! (<= revenue-amount-received (- maximum-uint-value existing-accumulated-revenue)) ERR-INVALID-AMOUNT)
    
    (map-set project-revenue-tracking project-id-input 
      {
        accumulated-total-revenue: (+ existing-accumulated-revenue revenue-amount-received),
        amount-already-distributed: (get amount-already-distributed revenue-tracking-data),
        most-recent-distribution-date: (get most-recent-distribution-date revenue-tracking-data)
      }
    )
    
    (var-set cooperative-treasury-balance (+ current-treasury-balance revenue-amount-received))
    
    (ok true)
  )
)

;; Public function to enable project managers to distribute accumulated profits to project contributors
;; Calculates available proceeds and marks distribution as completed
(define-public (execute-project-profit-distribution (project-id-input uint))
  (let (
    (project-data (unwrap! (map-get? farming-projects project-id-input) ERR-PROJECT-NOT-FOUND))
    (revenue-tracking-data (unwrap! (map-get? project-revenue-tracking project-id-input) ERR-PROJECT-NOT-FOUND))
    (total-accumulated-project-revenue (get accumulated-total-revenue revenue-tracking-data))
    (prior-distribution-amount (get amount-already-distributed revenue-tracking-data))
    (distributable-profit-proceeds (- total-accumulated-project-revenue prior-distribution-amount))
  )
    (asserts! (is-eq tx-sender (get project-lead-manager project-data)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> distributable-profit-proceeds u0) ERR-INSUFFICIENT-FUNDS)
    
    (map-set project-revenue-tracking project-id-input 
      {
        accumulated-total-revenue: (get accumulated-total-revenue revenue-tracking-data),
        amount-already-distributed: total-accumulated-project-revenue,
        most-recent-distribution-date: block-height
      }
    )
    
    (ok distributable-profit-proceeds)
  )
)

;; Read-only function to compute member's proportional profit entitlement from a project
;; Returns percentage share based on investment contribution ratio
(define-read-only (compute-member-profit-entitlement-percentage (project-id-input uint) (member-principal-input principal))
  (let (
    (project-data (map-get? farming-projects project-id-input))
    (member-investment-data (map-get? member-project-investments { project-identifier: project-id-input, contributing-member: member-principal-input }))
  )
    (match project-data
      project-info (match member-investment-data
        investment-info (let (
          (member-investment-amount (get investment-amount investment-info))
          (total-project-investment (get collected-investment-amount project-info))
        )
          (if (> total-project-investment u0)
            (some (/ (* member-investment-amount u100) total-project-investment))
            none
          )
        )
        none
      )
      none
    )
  )
)

;; Public function to create governance proposals for cooperative decision-making
;; Validates proposal parameters and initializes voting period
(define-public (create-governance-proposal 
  (proposal-title-input (string-ascii 100))
  (proposal-description-input (string-ascii 300))
  (proposal-type-input (string-ascii 30))
  (optional-target-member (optional principal))
  (optional-monetary-amount (optional uint))
)
  (let (
    (proposal-id-assignment (var-get upcoming-proposal-identifier))
    (proposal-creator-member-profile (unwrap! (map-get? member-profiles tx-sender) ERR-MEMBER-NOT-FOUND))
    (voting-deadline-block-number (+ block-height voting-period-in-blocks))
  )
    (asserts! (get member-active-status proposal-creator-member-profile) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-proposal-title-valid proposal-title-input) ERR-INVALID-STRING-LENGTH)
    (asserts! (is-proposal-description-valid proposal-description-input) ERR-INVALID-STRING-LENGTH)
    (asserts! (is-proposal-type-supported proposal-type-input) ERR-INVALID-INPUT)
    (asserts! (is-proposal-target-valid proposal-type-input optional-target-member) ERR-INVALID-INPUT)
    (asserts! (is-proposal-monetary-amount-valid proposal-type-input optional-monetary-amount) ERR-INVALID-AMOUNT)
    (asserts! (<= voting-period-in-blocks (- maximum-uint-value block-height)) ERR-INVALID-INPUT)
    
    (map-set governance-proposals proposal-id-assignment {
      proposal-creator: tx-sender,
      proposal-subject-title: proposal-title-input,
      proposal-detailed-description: proposal-description-input,
      proposal-category-type: proposal-type-input,
      target-member-principal: optional-target-member,
      proposal-monetary-amount: optional-monetary-amount,
      accumulated-affirmative-votes: u0,
      accumulated-negative-votes: u0,
      proposal-voting-deadline-block: voting-deadline-block-number,
      proposal-execution-status: false
    })
    
    (var-set upcoming-proposal-identifier (+ proposal-id-assignment u1))
    
    (ok proposal-id-assignment)
  )
)

;; Public function to allow members to cast weighted votes on governance proposals
;; Prevents double voting, validates voting period, and accumulates share-weighted vote totals
(define-public (cast-member-vote-on-proposal (proposal-id-input uint) (member-voting-affirmatively bool))
  (let (
    (proposal-data (unwrap! (map-get? governance-proposals proposal-id-input) ERR-PROJECT-NOT-FOUND))
    (voting-member-profile (unwrap! (map-get? member-profiles tx-sender) ERR-MEMBER-NOT-FOUND))
    (prior-vote-record (map-get? voting-registry { proposal-identifier: proposal-id-input, voting-member: tx-sender }))
    (member-voting-power-shares (get equity-shares voting-member-profile))
    (current-affirmative-vote-total (get accumulated-affirmative-votes proposal-data))
    (current-negative-vote-total (get accumulated-negative-votes proposal-data))
  )
    (asserts! (get member-active-status voting-member-profile) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (< block-height (get proposal-voting-deadline-block proposal-data)) ERR-VOTING-PERIOD-ENDED)
    (asserts! (is-none prior-vote-record) ERR-ALREADY-VOTED)
    (asserts! (> member-voting-power-shares u0) ERR-INVALID-AMOUNT)
    
    (if member-voting-affirmatively
      (asserts! (<= member-voting-power-shares (- maximum-uint-value current-affirmative-vote-total)) ERR-INVALID-AMOUNT)
      (asserts! (<= member-voting-power-shares (- maximum-uint-value current-negative-vote-total)) ERR-INVALID-AMOUNT)
    )
    
    (map-set voting-registry 
      { proposal-identifier: proposal-id-input, voting-member: tx-sender }
      { member-voted-flag: true, member-vote-direction: (if member-voting-affirmatively "FOR" "AGAINST") }
    )
    
    (map-set governance-proposals proposal-id-input 
      {
        proposal-creator: (get proposal-creator proposal-data),
        proposal-subject-title: (get proposal-subject-title proposal-data),
        proposal-detailed-description: (get proposal-detailed-description proposal-data),
        proposal-category-type: (get proposal-category-type proposal-data),
        target-member-principal: (get target-member-principal proposal-data),
        proposal-monetary-amount: (get proposal-monetary-amount proposal-data),
        accumulated-affirmative-votes: (if member-voting-affirmatively 
          (+ current-affirmative-vote-total member-voting-power-shares)
          current-affirmative-vote-total
        ),
        accumulated-negative-votes: (if member-voting-affirmatively 
          current-negative-vote-total
          (+ current-negative-vote-total member-voting-power-shares)
        ),
        proposal-voting-deadline-block: (get proposal-voting-deadline-block proposal-data),
        proposal-execution-status: (get proposal-execution-status proposal-data)
      }
    )
    
    (ok true)
  )
)

;; Read-only function to retrieve stored member profile information and activity status
(define-read-only (query-member-profile-details (member-principal-input principal))
  (map-get? member-profiles member-principal-input)
)

;; Read-only function to retrieve complete farming project information and status
(define-read-only (query-farming-project-details (project-id-input uint))
  (map-get? farming-projects project-id-input)
)

;; Read-only function to retrieve revenue tracking and distribution history for projects
(define-read-only (query-project-revenue-tracking-details (project-id-input uint))
  (map-get? project-revenue-tracking project-id-input)
)

;; Read-only function to retrieve specific member investment records for a project
(define-read-only (query-member-investment-in-project (project-id-input uint) (member-principal-input principal))
  (map-get? member-project-investments { project-identifier: project-id-input, contributing-member: member-principal-input })
)

;; Read-only function to retrieve complete governance proposal information and voting results
(define-read-only (query-governance-proposal-details (proposal-id-input uint))
  (map-get? governance-proposals proposal-id-input)
)

;; Read-only function to retrieve aggregate cooperative statistics and performance metrics
(define-read-only (query-cooperative-system-statistics)
  {
    total-active-members: (var-get current-total-active-members),
    total-outstanding-equity-shares: (var-get current-total-equity-shares),
    current-treasury-reserve-balance: (var-get cooperative-treasury-balance),
    next-pending-project-identifier: (var-get upcoming-project-identifier),
    next-pending-proposal-identifier: (var-get upcoming-proposal-identifier)
  }
)

;; Read-only function to verify whether a member possesses active voting rights
(define-read-only (check-member-has-active-voting-rights (member-principal-input principal))
  (match (map-get? member-profiles member-principal-input)
    member-profile-data (get member-active-status member-profile-data)
    false
  )
)

;; Read-only function to calculate total number of votes cast for and against a proposal
(define-read-only (query-proposal-total-voting-participation (proposal-id-input uint))
  (match (map-get? governance-proposals proposal-id-input)
    proposal-data (+ (get accumulated-affirmative-votes proposal-data) (get accumulated-negative-votes proposal-data))
    u0
  )
)