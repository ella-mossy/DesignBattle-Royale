;; Design Battle Royale - Graphic Design Contest Smart Contract
;; A community-driven design competition platform with voting and prizes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-contest-not-found (err u101))
(define-constant err-contest-not-active (err u102))
(define-constant err-already-submitted (err u103))
(define-constant err-not-submitted (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-contest-ended (err u106))
(define-constant err-contest-not-ended (err u107))
(define-constant err-insufficient-funds (err u108))
(define-constant err-no-submissions (err u109))
(define-constant err-invalid-url (err u110))

;; Data Variables
(define-data-var contest-nonce uint u0)

;; Data Maps
(define-map contests
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        prize-pool: uint,
        start-block: uint,
        end-block: uint,
        is-finalized: bool,
        winner: (optional principal),
        total-submissions: uint
    }
)

(define-map submissions
    {contest-id: uint, designer: principal}
    {
        design-url: (string-ascii 256),
        submission-block: uint,
        vote-count: uint
    }
)

(define-map votes
    {contest-id: uint, voter: principal}
    principal ;; the designer they voted for
)

(define-map designer-contests
    {contest-id: uint, designer: principal}
    bool
)

;; Read-only functions
(define-read-only (get-contest (contest-id uint))
    (map-get? contests contest-id)
)

(define-read-only (get-submission (contest-id uint) (designer principal))
    (map-get? submissions {contest-id: contest-id, designer: designer})
)

(define-read-only (has-voted (contest-id uint) (voter principal))
    (is-some (map-get? votes {contest-id: contest-id, voter: voter}))
)

(define-read-only (get-vote (contest-id uint) (voter principal))
    (map-get? votes {contest-id: contest-id, voter: voter})
)

(define-read-only (get-current-contest-id)
    (var-get contest-nonce)
)

;; Private functions
(define-private (is-contest-active (contest-id uint))
    (match (map-get? contests contest-id)
        contest (and 
            (>= stacks-block-height (get start-block contest))
            (< stacks-block-height (get end-block contest))
            (not (get is-finalized contest))
        )
        false
    )
)

(define-private (is-contest-ended (contest-id uint))
    (match (map-get? contests contest-id)
        contest (>= stacks-block-height (get end-block contest))
        false
    )
)

;; Public functions

;; Create a new contest
(define-public (create-contest 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (duration-blocks uint)
    (prize-amount uint))
    (let
        (
            (new-contest-id (+ (var-get contest-nonce) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration-blocks))
        )
        ;; Transfer prize to contract
        (try! (stx-transfer? prize-amount tx-sender (as-contract tx-sender)))
        
        ;; Create contest
        (map-set contests new-contest-id {
            creator: tx-sender,
            title: title,
            description: description,
            prize-pool: prize-amount,
            start-block: start-block,
            end-block: end-block,
            is-finalized: false,
            winner: none,
            total-submissions: u0
        })
        
        ;; Increment nonce
        (var-set contest-nonce new-contest-id)
        
        (ok new-contest-id)
    )
)

;; Submit a design
(define-public (submit-design (contest-id uint) (design-url (string-ascii 256)))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-contest-not-found))
            (existing-submission (map-get? submissions {contest-id: contest-id, designer: tx-sender}))
        )
        ;; Check contest is active
        (asserts! (is-contest-active contest-id) err-contest-not-active)
        
        ;; Check hasn't already submitted
        (asserts! (is-none existing-submission) err-already-submitted)
        
        ;; Validate URL is not empty
        (asserts! (> (len design-url) u0) err-invalid-url)
        
        ;; Create submission
        (map-set submissions 
            {contest-id: contest-id, designer: tx-sender}
            {
                design-url: design-url,
                submission-block: stacks-block-height,
                vote-count: u0
            }
        )
        
        ;; Mark designer as participant
        (map-set designer-contests {contest-id: contest-id, designer: tx-sender} true)
        
        ;; Update total submissions
        (map-set contests contest-id 
            (merge contest {total-submissions: (+ (get total-submissions contest) u1)})
        )
        
        (ok true)
    )
)

;; Vote for a design
(define-public (vote-for-design (contest-id uint) (designer principal))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-contest-not-found))
            (submission (unwrap! (map-get? submissions {contest-id: contest-id, designer: designer}) err-not-submitted))
            (existing-vote (map-get? votes {contest-id: contest-id, voter: tx-sender}))
        )
        ;; Check contest is active
        (asserts! (is-contest-active contest-id) err-contest-not-active)
        
        ;; Check hasn't already voted
        (asserts! (is-none existing-vote) err-already-voted)
        
        ;; Record vote
        (map-set votes {contest-id: contest-id, voter: tx-sender} designer)
        
        ;; Increment vote count
        (map-set submissions 
            {contest-id: contest-id, designer: designer}
            (merge submission {vote-count: (+ (get vote-count submission) u1)})
        )
        
        (ok true)
    )
)

;; Finalize contest and determine winner
(define-public (finalize-contest (contest-id uint))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-contest-not-found))
        )
        ;; Check contest has ended
        (asserts! (is-contest-ended contest-id) err-contest-not-ended)
        
        ;; Check not already finalized
        (asserts! (not (get is-finalized contest)) err-contest-ended)
        
        ;; Check there are submissions
        (asserts! (> (get total-submissions contest) u0) err-no-submissions)
        
        ;; Mark as finalized (winner determined off-chain or by next function)
        (map-set contests contest-id 
            (merge contest {is-finalized: true})
        )
        
        (ok true)
    )
)

;; Declare winner and distribute prize (only creator or owner)
(define-public (declare-winner (contest-id uint) (winner principal))
    (let
        (
            (contest (unwrap! (map-get? contests contest-id) err-contest-not-found))
            (submission (unwrap! (map-get? submissions {contest-id: contest-id, designer: winner}) err-not-submitted))
        )
        ;; Check caller is contest creator or contract owner
        (asserts! (or (is-eq tx-sender (get creator contest)) (is-eq tx-sender contract-owner)) err-owner-only)
        
        ;; Check contest is finalized
        (asserts! (get is-finalized contest) err-contest-not-ended)
        
        ;; Check winner hasn't been set
        (asserts! (is-none (get winner contest)) err-contest-ended)
        
        ;; Set winner
        (map-set contests contest-id 
            (merge contest {winner: (some winner)})
        )
        
        ;; Transfer prize to winner
        (try! (as-contract (stx-transfer? (get prize-pool contest) tx-sender winner)))
        
        (ok true)
    )
)

;; Get submission details with vote count
(define-read-only (get-submission-with-votes (contest-id uint) (designer principal))
    (map-get? submissions {contest-id: contest-id, designer: designer})
)

;; Check if address has submitted to contest
(define-read-only (has-submitted (contest-id uint) (designer principal))
    (is-some (map-get? submissions {contest-id: contest-id, designer: designer}))
)