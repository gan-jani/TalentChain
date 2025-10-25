;; title: TalentChain
;; version: 1.0.0
;; summary: Performance booking protocol with collaborative selection
;; description: A decentralized platform for booking performers with community-driven selection process

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-insufficient-votes (err u107))
(define-constant err-booking-not-open (err u108))
(define-constant err-invalid-amount (err u109))

;; data vars
(define-data-var booking-nonce uint u0)
(define-data-var performer-nonce uint u0)
(define-data-var min-votes-required uint u3)

;; data maps

;; Booking structure
(define-map bookings
    { booking-id: uint }
    {
        organizer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        venue: (string-ascii 100),
        event-date: uint,
        budget: uint,
        status: (string-ascii 20),
        selected-performer: (optional uint),
        created-at: uint
    }
)

;; Performer proposals for bookings
(define-map performer-proposals
    { proposal-id: uint }
    {
        booking-id: uint,
        performer: principal,
        performer-name: (string-ascii 50),
        bio: (string-utf8 300),
        proposed-fee: uint,
        votes: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

;; Voting tracking
(define-map votes
    { booking-id: uint, voter: principal, proposal-id: uint }
    { voted: bool, vote-time: uint }
)

;; Authorized voters for bookings
(define-map authorized-voters
    { booking-id: uint, voter: principal }
    { authorized: bool }
)

;; Booking organizers
(define-map organizers
    { organizer: principal }
    { active: bool, total-bookings: uint }
)

;; Performer profiles
(define-map performers
    { performer: principal }
    {
        name: (string-ascii 50),
        total-performances: uint,
        rating: uint,
        active: bool
    }
)

;; Helper function to get next booking ID
(define-private (get-next-booking-id)
    (let ((current-nonce (var-get booking-nonce)))
        (var-set booking-nonce (+ current-nonce u1))
        current-nonce
    )
)

;; Helper function to get next performer proposal ID
(define-private (get-next-proposal-id)
    (let ((current-nonce (var-get performer-nonce)))
        (var-set performer-nonce (+ current-nonce u1))
        current-nonce
    )
)

;; public functions

;; Create a new booking
(define-public (create-booking
    (title (string-ascii 100))
    (description (string-utf8 500))
    (venue (string-ascii 100))
    (event-date uint)
    (budget uint))
    (let
        (
            (booking-id (get-next-booking-id))
            (organizer tx-sender)
        )
        (asserts! (> budget u0) err-invalid-amount)

        ;; Create booking
        (map-set bookings
            { booking-id: booking-id }
            {
                organizer: organizer,
                title: title,
                description: description,
                venue: venue,
                event-date: event-date,
                budget: budget,
                status: "open",
                selected-performer: none,
                created-at: stacks-block-height
            }
        )

        ;; Register organizer
        (map-set organizers
            { organizer: organizer }
            {
                active: true,
                total-bookings: (+ (default-to u0 (get total-bookings (map-get? organizers { organizer: organizer }))) u1)
            }
        )

        ;; Organizer is automatically authorized voter
        (map-set authorized-voters
            { booking-id: booking-id, voter: organizer }
            { authorized: true }
        )

        (ok booking-id)
    )
)

;; Submit a performer proposal for a booking
(define-public (submit-proposal
    (booking-id uint)
    (performer-name (string-ascii 50))
    (bio (string-utf8 300))
    (proposed-fee uint))
    (let
        (
            (proposal-id (get-next-proposal-id))
            (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
            (performer tx-sender)
        )
        (asserts! (is-eq (get status booking) "open") err-booking-not-open)
        (asserts! (> proposed-fee u0) err-invalid-amount)
        (asserts! (<= proposed-fee (get budget booking)) err-invalid-amount)

        ;; Create proposal
        (map-set performer-proposals
            { proposal-id: proposal-id }
            {
                booking-id: booking-id,
                performer: performer,
                performer-name: performer-name,
                bio: bio,
                proposed-fee: proposed-fee,
                votes: u0,
                status: "pending",
                created-at: stacks-block-height
            }
        )

        ;; Register/update performer profile
        (map-set performers
            { performer: performer }
            {
                name: performer-name,
                total-performances: (default-to u0 (get total-performances (map-get? performers { performer: performer }))),
                rating: (default-to u0 (get rating (map-get? performers { performer: performer }))),
                active: true
            }
        )

        (ok proposal-id)
    )
)

;; Add authorized voter to a booking
(define-public (add-authorized-voter (booking-id uint) (voter principal))
    (let
        (
            (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get organizer booking)) err-unauthorized)
        (asserts! (is-eq (get status booking) "open") err-invalid-status)

        (map-set authorized-voters
            { booking-id: booking-id, voter: voter }
            { authorized: true }
        )

        (ok true)
    )
)

;; Vote for a performer proposal
(define-public (vote-for-proposal (booking-id uint) (proposal-id uint))
    (let
        (
            (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
            (proposal (unwrap! (map-get? performer-proposals { proposal-id: proposal-id }) err-not-found))
            (voter tx-sender)
            (voter-auth (unwrap! (map-get? authorized-voters { booking-id: booking-id, voter: voter }) err-unauthorized))
        )
        (asserts! (get authorized voter-auth) err-unauthorized)
        (asserts! (is-eq (get status booking) "open") err-voting-closed)
        (asserts! (is-eq (get booking-id proposal) booking-id) err-not-found)
        (asserts! (is-none (map-get? votes { booking-id: booking-id, voter: voter, proposal-id: proposal-id })) err-already-voted)

        ;; Record vote
        (map-set votes
            { booking-id: booking-id, voter: voter, proposal-id: proposal-id }
            { voted: true, vote-time: stacks-block-height }
        )

        ;; Increment vote count
        (map-set performer-proposals
            { proposal-id: proposal-id }
            (merge proposal { votes: (+ (get votes proposal) u1) })
        )

        (ok true)
    )
)

;; Select winning performer based on votes
(define-public (select-performer (booking-id uint) (proposal-id uint))
    (let
        (
            (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
            (proposal (unwrap! (map-get? performer-proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get organizer booking)) err-unauthorized)
        (asserts! (is-eq (get status booking) "open") err-invalid-status)
        (asserts! (is-eq (get booking-id proposal) booking-id) err-not-found)
        (asserts! (>= (get votes proposal) (var-get min-votes-required)) err-insufficient-votes)

        ;; Update booking with selected performer
        (map-set bookings
            { booking-id: booking-id }
            (merge booking {
                status: "confirmed",
                selected-performer: (some proposal-id)
            })
        )

        ;; Update proposal status
        (map-set performer-proposals
            { proposal-id: proposal-id }
            (merge proposal { status: "accepted" })
        )

        ;; Update performer stats
        (let
            (
                (performer-info (unwrap! (map-get? performers { performer: (get performer proposal) }) err-not-found))
            )
            (map-set performers
                { performer: (get performer proposal) }
                (merge performer-info {
                    total-performances: (+ (get total-performances performer-info) u1)
                })
            )
        )

        (ok true)
    )
)

;; Complete a booking
(define-public (complete-booking (booking-id uint))
    (let
        (
            (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get organizer booking)) err-unauthorized)
        (asserts! (is-eq (get status booking) "confirmed") err-invalid-status)

        (map-set bookings
            { booking-id: booking-id }
            (merge booking { status: "completed" })
        )

        (ok true)
    )
)

;; Cancel a booking
(define-public (cancel-booking (booking-id uint))
    (let
        (
            (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get organizer booking)) err-unauthorized)
        (asserts! (or (is-eq (get status booking) "open") (is-eq (get status booking) "confirmed")) err-invalid-status)

        (map-set bookings
            { booking-id: booking-id }
            (merge booking { status: "cancelled" })
        )

        (ok true)
    )
)

;; Set minimum votes required (owner only)
(define-public (set-min-votes (new-min uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-votes-required new-min)
        (ok true)
    )
)

;; read only functions

;; Get booking details
(define-read-only (get-booking (booking-id uint))
    (ok (map-get? bookings { booking-id: booking-id }))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? performer-proposals { proposal-id: proposal-id }))
)

;; Get performer profile
(define-read-only (get-performer (performer principal))
    (ok (map-get? performers { performer: performer }))
)

;; Check if voter is authorized
(define-read-only (is-authorized-voter (booking-id uint) (voter principal))
    (ok (default-to false (get authorized (map-get? authorized-voters { booking-id: booking-id, voter: voter }))))
)

;; Check if user has voted for a proposal
(define-read-only (has-voted (booking-id uint) (voter principal) (proposal-id uint))
    (ok (is-some (map-get? votes { booking-id: booking-id, voter: voter, proposal-id: proposal-id })))
)

;; Get minimum votes required
(define-read-only (get-min-votes-required)
    (ok (var-get min-votes-required))
)

;; Get current booking nonce
(define-read-only (get-booking-count)
    (ok (var-get booking-nonce))
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
    (ok (var-get performer-nonce))
)
