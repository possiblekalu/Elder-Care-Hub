;; Smart Elderly Care Coordination Contract
;; This contract manages scheduling and payments for elderly care services

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-CARE-PROVIDER (err u101))
(define-constant ERR-INVALID-SERVICE-TYPE (err u102))
(define-constant ERR-APPOINTMENT-NOT-FOUND (err u103))
(define-constant ERR-APPOINTMENT-ALREADY-EXISTS (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-INVALID-TIMESTAMP (err u106))
(define-constant ERR-APPOINTMENT-CANNOT-BE-CANCELLED (err u107))
(define-constant ERR-INVALID-RATING (err u108))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u109))
(define-constant ERR-SERVICE-NOT-COMPLETED (err u110))
(define-constant ERR-INVALID-INPUT (err u111))
(define-constant ERR-INVALID-NAME (err u112))
(define-constant ERR-INVALID-RATE (err u113))
(define-constant ERR-INVALID-DURATION (err u114))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Service type constants for validation
(define-constant SERVICE-MEDICAL u1)
(define-constant SERVICE-COMPANIONSHIP u2)
(define-constant SERVICE-HOUSEKEEPING u3)
(define-constant SERVICE-MEAL-PREPARATION u4)
(define-constant SERVICE-TRANSPORTATION u5)
(define-constant SERVICE-PERSONAL-CARE u6)

;; Appointment status constants
(define-constant STATUS-SCHEDULED u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

;; Validation constants
(define-constant MIN-HOURLY-RATE u1)
(define-constant MAX-HOURLY-RATE u10000)
(define-constant MIN-DURATION u1)
(define-constant MAX-DURATION u24)
(define-constant MIN-NAME-LENGTH u1)
(define-constant MAX-NAME-LENGTH u100)

;; Data structures
;; Care provider registration data
(define-map care-providers
    { provider-id: principal }
    {
        name: (string-ascii 100),
        specialties: (list 10 uint),
        hourly-rate: uint,
        rating: uint,
        total-reviews: uint,
        is-verified: bool,
        registration-block: uint
    }
)

;; Elderly client profiles
(define-map elderly-profiles
    { client-id: principal }
    {
        name: (string-ascii 100),
        emergency-contact: principal,
        medical-conditions: (string-ascii 500),
        preferred-services: (list 10 uint),
        registration-block: uint
    }
)

;; Care appointments
(define-map appointments
    { appointment-id: uint }
    {
        client-id: principal,
        provider-id: principal,
        service-type: uint,
        scheduled-time: uint,
        duration-hours: uint,
        total-cost: uint,
        status: uint,
        special-instructions: (string-ascii 200),
        created-block: uint
    }
)

;; Payment records
(define-map payments
    { payment-id: uint }
    {
        appointment-id: uint,
        payer: principal,
        amount: uint,
        payment-block: uint,
        is-processed: bool
    }
)

;; Service reviews and ratings
(define-map service-reviews
    { review-id: uint }
    {
        appointment-id: uint,
        reviewer: principal,
        provider-id: principal,
        rating: uint,
        review-text: (string-ascii 300),
        review-block: uint
    }
)

;; Counter variables for unique IDs
(define-data-var next-appointment-id uint u1)
(define-data-var next-payment-id uint u1)
(define-data-var next-review-id uint u1)

;; Emergency contact mappings
(define-map emergency-contacts
    { client-id: principal }
    { contact: principal }
)

;; Provider availability schedules
(define-map provider-availability
    { provider-id: principal, date: uint }
    { available-slots: (list 24 bool) }
)

;; Validation functions
;; Check if service type is valid
(define-private (is-valid-service-type (service-type uint))
    (or 
        (is-eq service-type SERVICE-MEDICAL)
        (or (is-eq service-type SERVICE-COMPANIONSHIP)
            (or (is-eq service-type SERVICE-HOUSEKEEPING)
                (or (is-eq service-type SERVICE-MEAL-PREPARATION)
                    (or (is-eq service-type SERVICE-TRANSPORTATION)
                        (is-eq service-type SERVICE-PERSONAL-CARE))))))
)

;; Check if rating is valid (1-5 scale)
(define-private (is-valid-rating (rating uint))
    (and (>= rating u1) (<= rating u5))
)

;; Check if timestamp is in the future
(define-private (is-future-timestamp (timestamp uint))
    (> timestamp block-height)
)

;; Check if name is valid
(define-private (is-valid-name (name (string-ascii 100)))
    (and (>= (len name) MIN-NAME-LENGTH) (<= (len name) MAX-NAME-LENGTH))
)

;; Check if hourly rate is valid
(define-private (is-valid-hourly-rate (rate uint))
    (and (>= rate MIN-HOURLY-RATE) (<= rate MAX-HOURLY-RATE))
)

;; Check if duration is valid
(define-private (is-valid-duration (duration uint))
    (and (>= duration MIN-DURATION) (<= duration MAX-DURATION))
)

;; Check if appointment ID is valid
(define-private (is-valid-appointment-id (appointment-id uint))
    (and (>= appointment-id u1) (< appointment-id (var-get next-appointment-id)))
)

;; Check if provider exists and is valid
(define-private (is-valid-provider (provider-id principal))
    (is-some (map-get? care-providers { provider-id: provider-id }))
)

;; Check if client exists and is valid
(define-private (is-valid-client (client-id principal))
    (is-some (map-get? elderly-profiles { client-id: client-id }))
)

;; Check if medical conditions text is valid
(define-private (is-valid-medical-conditions (conditions (string-ascii 500)))
    (<= (len conditions) u500)
)

;; Check if special instructions text is valid
(define-private (is-valid-special-instructions (instructions (string-ascii 200)))
    (<= (len instructions) u200)
)

;; Check if review text is valid
(define-private (is-valid-review-text (text (string-ascii 300)))
    (and (>= (len text) u1) (<= (len text) u300))
)

;; Provider registration and management functions
;; Register a new care provider
(define-public (register-care-provider 
    (name (string-ascii 100))
    (specialties (list 10 uint))
    (hourly-rate uint))
    (let 
        ((provider-id tx-sender))
        ;; Validate inputs
        (asserts! (is-valid-name name) ERR-INVALID-NAME)
        (asserts! (is-valid-hourly-rate hourly-rate) ERR-INVALID-RATE)
        (asserts! (fold validate-specialty-list specialties true) ERR-INVALID-SERVICE-TYPE)
        
        ;; Store provider information
        (map-set care-providers
            { provider-id: provider-id }
            {
                name: name,
                specialties: specialties,
                hourly-rate: hourly-rate,
                rating: u0,
                total-reviews: u0,
                is-verified: false,
                registration-block: block-height
            }
        )
        (ok provider-id)
    )
)

;; Helper function to validate specialty list
(define-private (validate-specialty-list (specialty uint) (acc bool))
    (and acc (is-valid-service-type specialty))
)

;; Update provider hourly rate
(define-public (update-provider-rate (new-rate uint))
    (let 
        ((provider-id tx-sender)
         (provider-data (unwrap! (map-get? care-providers { provider-id: provider-id }) ERR-INVALID-CARE-PROVIDER)))
        
        ;; Validate input
        (asserts! (is-valid-hourly-rate new-rate) ERR-INVALID-RATE)
        
        (map-set care-providers
            { provider-id: provider-id }
            (merge provider-data { hourly-rate: new-rate })
        )
        (ok true)
    )
)

;; Verify a care provider (only contract owner)
(define-public (verify-provider (provider-id principal))
    (let 
        ((provider-data (unwrap! (map-get? care-providers { provider-id: provider-id }) ERR-INVALID-CARE-PROVIDER)))
        
        ;; Validate inputs
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-provider provider-id) ERR-INVALID-CARE-PROVIDER)
        
        (map-set care-providers
            { provider-id: provider-id }
            (merge provider-data { is-verified: true })
        )
        (ok true)
    )
)

;; Client registration and profile management
;; Register elderly client profile
(define-public (register-elderly-client
    (name (string-ascii 100))
    (emergency-contact principal)
    (medical-conditions (string-ascii 500))
    (preferred-services (list 10 uint)))
    (let 
        ((client-id tx-sender))
        ;; Validate inputs
        (asserts! (is-valid-name name) ERR-INVALID-NAME)
        (asserts! (not (is-eq emergency-contact tx-sender)) ERR-INVALID-INPUT)
        (asserts! (is-valid-medical-conditions medical-conditions) ERR-INVALID-INPUT)
        (asserts! (fold validate-specialty-list preferred-services true) ERR-INVALID-SERVICE-TYPE)
        
        ;; Store client profile
        (map-set elderly-profiles
            { client-id: client-id }
            {
                name: name,
                emergency-contact: emergency-contact,
                medical-conditions: medical-conditions,
                preferred-services: preferred-services,
                registration-block: block-height
            }
        )
        
        ;; Set emergency contact mapping
        (map-set emergency-contacts
            { client-id: client-id }
            { contact: emergency-contact }
        )
        (ok client-id)
    )
)

;; Update client emergency contact
(define-public (update-emergency-contact (new-contact principal))
    (let 
        ((client-id tx-sender)
         (client-data (unwrap! (map-get? elderly-profiles { client-id: client-id }) ERR-UNAUTHORIZED-ACCESS)))
        
        ;; Validate input
        (asserts! (not (is-eq new-contact tx-sender)) ERR-INVALID-INPUT)
        
        (map-set elderly-profiles
            { client-id: client-id }
            (merge client-data { emergency-contact: new-contact })
        )
        
        (map-set emergency-contacts
            { client-id: client-id }
            { contact: new-contact }
        )
        (ok true)
    )
)

;; Appointment scheduling functions
;; Schedule a care appointment
(define-public (schedule-appointment
    (provider-id principal)
    (service-type uint)
    (scheduled-time uint)
    (duration-hours uint)
    (special-instructions (string-ascii 200)))
    (let 
        ((client-id tx-sender)
         (appointment-id (var-get next-appointment-id))
         (provider-data (unwrap! (map-get? care-providers { provider-id: provider-id }) ERR-INVALID-CARE-PROVIDER))
         (total-cost (* (get hourly-rate provider-data) duration-hours)))
        
        ;; Validate inputs
        (asserts! (is-valid-provider provider-id) ERR-INVALID-CARE-PROVIDER)
        (asserts! (is-valid-service-type service-type) ERR-INVALID-SERVICE-TYPE)
        (asserts! (is-future-timestamp scheduled-time) ERR-INVALID-TIMESTAMP)
        (asserts! (is-valid-duration duration-hours) ERR-INVALID-DURATION)
        (asserts! (is-valid-special-instructions special-instructions) ERR-INVALID-INPUT)
        (asserts! (is-none (map-get? appointments { appointment-id: appointment-id })) ERR-APPOINTMENT-ALREADY-EXISTS)
        
        ;; Create appointment
        (map-set appointments
            { appointment-id: appointment-id }
            {
                client-id: client-id,
                provider-id: provider-id,
                service-type: service-type,
                scheduled-time: scheduled-time,
                duration-hours: duration-hours,
                total-cost: total-cost,
                status: STATUS-SCHEDULED,
                special-instructions: special-instructions,
                created-block: block-height
            }
        )
        
        ;; Increment appointment counter
        (var-set next-appointment-id (+ appointment-id u1))
        (ok appointment-id)
    )
)

;; Cancel an appointment
(define-public (cancel-appointment (appointment-id uint))
    (let 
        ((appointment-data (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-APPOINTMENT-NOT-FOUND)))
        
        ;; Validate input
        (asserts! (is-valid-appointment-id appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        
        ;; Check authorization (client or provider can cancel)
        (asserts! (or (is-eq tx-sender (get client-id appointment-data))
                     (is-eq tx-sender (get provider-id appointment-data))) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Check if appointment can be cancelled
        (asserts! (is-eq (get status appointment-data) STATUS-SCHEDULED) ERR-APPOINTMENT-CANNOT-BE-CANCELLED)
        
        ;; Update appointment status
        (map-set appointments
            { appointment-id: appointment-id }
            (merge appointment-data { status: STATUS-CANCELLED })
        )
        (ok true)
    )
)

;; Update appointment status
(define-public (update-appointment-status (appointment-id uint) (new-status uint))
    (let 
        ((appointment-data (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-APPOINTMENT-NOT-FOUND)))
        
        ;; Validate inputs
        (asserts! (is-valid-appointment-id appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        (asserts! (or (is-eq new-status STATUS-SCHEDULED)
                     (or (is-eq new-status STATUS-IN-PROGRESS)
                         (or (is-eq new-status STATUS-COMPLETED)
                             (is-eq new-status STATUS-CANCELLED)))) ERR-INVALID-INPUT)
        
        ;; Only provider can update status
        (asserts! (is-eq tx-sender (get provider-id appointment-data)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Update status
        (map-set appointments
            { appointment-id: appointment-id }
            (merge appointment-data { status: new-status })
        )
        (ok true)
    )
)

;; Payment tracking map to avoid circular dependencies
(define-map appointment-payments
    { appointment-id: uint }
    { payment-id: uint, is-paid: bool }
)

;; Payment processing functions
;; Process payment for appointment
(define-public (process-payment (appointment-id uint))
    (let 
        ((appointment-data (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-APPOINTMENT-NOT-FOUND))
         (payment-id (var-get next-payment-id))
         (total-cost (get total-cost appointment-data)))
        
        ;; Validate inputs
        (asserts! (is-valid-appointment-id appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        
        ;; Check if payer is client or authorized contact
        (asserts! (is-eq tx-sender (get client-id appointment-data)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Check if payment already processed for this appointment
        (asserts! (is-none (map-get? appointment-payments { appointment-id: appointment-id })) ERR-PAYMENT-ALREADY-PROCESSED)
        
        ;; Transfer payment to provider
        (try! (stx-transfer? total-cost tx-sender (get provider-id appointment-data)))
        
        ;; Record payment
        (map-set payments
            { payment-id: payment-id }
            {
                appointment-id: appointment-id,
                payer: tx-sender,
                amount: total-cost,
                payment-block: block-height,
                is-processed: true
            }
        )
        
        ;; Record payment tracking
        (map-set appointment-payments
            { appointment-id: appointment-id }
            { payment-id: payment-id, is-paid: true }
        )
        
        ;; Increment payment counter
        (var-set next-payment-id (+ payment-id u1))
        (ok payment-id)
    )
)

;; Emergency payment by contact
(define-public (emergency-payment (appointment-id uint) (client-id principal))
    (let 
        ((appointment-data (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-APPOINTMENT-NOT-FOUND))
         (emergency-contact-data (unwrap! (map-get? emergency-contacts { client-id: client-id }) ERR-UNAUTHORIZED-ACCESS))
         (payment-id (var-get next-payment-id))
         (total-cost (get total-cost appointment-data)))
        
        ;; Validate inputs
        (asserts! (is-valid-appointment-id appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        (asserts! (is-valid-client client-id) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Verify caller is emergency contact
        (asserts! (is-eq tx-sender (get contact emergency-contact-data)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Verify appointment belongs to the client
        (asserts! (is-eq (get client-id appointment-data) client-id) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Check if payment already processed
        (asserts! (is-none (map-get? appointment-payments { appointment-id: appointment-id })) ERR-PAYMENT-ALREADY-PROCESSED)
        
        ;; Process payment
        (try! (stx-transfer? total-cost tx-sender (get provider-id appointment-data)))
        
        ;; Record payment
        (map-set payments
            { payment-id: payment-id }
            {
                appointment-id: appointment-id,
                payer: tx-sender,
                amount: total-cost,
                payment-block: block-height,
                is-processed: true
            }
        )
        
        ;; Record payment tracking
        (map-set appointment-payments
            { appointment-id: appointment-id }
            { payment-id: payment-id, is-paid: true }
        )
        
        (var-set next-payment-id (+ payment-id u1))
        (ok payment-id)
    )
)

;; Review and rating functions
;; Submit service review
(define-public (submit-review 
    (appointment-id uint)
    (rating uint)
    (review-text (string-ascii 300)))
    (let 
        ((appointment-data (unwrap! (map-get? appointments { appointment-id: appointment-id }) ERR-APPOINTMENT-NOT-FOUND))
         (review-id (var-get next-review-id))
         (provider-id (get provider-id appointment-data)))
        
        ;; Validate inputs
        (asserts! (is-valid-appointment-id appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        (asserts! (is-valid-rating rating) ERR-INVALID-RATING)
        (asserts! (is-valid-review-text review-text) ERR-INVALID-INPUT)
        (asserts! (is-eq tx-sender (get client-id appointment-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status appointment-data) STATUS-COMPLETED) ERR-SERVICE-NOT-COMPLETED)
        
        ;; Store review
        (map-set service-reviews
            { review-id: review-id }
            {
                appointment-id: appointment-id,
                reviewer: tx-sender,
                provider-id: provider-id,
                rating: rating,
                review-text: review-text,
                review-block: block-height
            }
        )
        
        ;; Update provider rating
        (try! (update-provider-rating provider-id rating))
        
        ;; Increment review counter
        (var-set next-review-id (+ review-id u1))
        (ok review-id)
    )
)

;; Update provider rating with new review
(define-private (update-provider-rating (provider-id principal) (new-rating uint))
    (let 
        ((provider-data (unwrap! (map-get? care-providers { provider-id: provider-id }) ERR-INVALID-CARE-PROVIDER))
         (current-rating (get rating provider-data))
         (total-reviews (get total-reviews provider-data))
         (new-total-reviews (+ total-reviews u1))
         (updated-rating (/ (+ (* current-rating total-reviews) new-rating) new-total-reviews)))
        
        (map-set care-providers
            { provider-id: provider-id }
            (merge provider-data 
                { 
                    rating: updated-rating,
                    total-reviews: new-total-reviews 
                })
        )
        (ok true)
    )
)

;; Query functions
;; Get provider information
(define-read-only (get-provider-info (provider-id principal))
    (map-get? care-providers { provider-id: provider-id })
)

;; Get client profile
(define-read-only (get-client-profile (client-id principal))
    (map-get? elderly-profiles { client-id: client-id })
)

;; Get appointment details
(define-read-only (get-appointment-details (appointment-id uint))
    (map-get? appointments { appointment-id: appointment-id })
)

;; Get payment information
(define-read-only (get-payment-info (payment-id uint))
    (map-get? payments { payment-id: payment-id })
)

;; Get service review
(define-read-only (get-service-review (review-id uint))
    (map-get? service-reviews { review-id: review-id })
)

;; Get payment information for appointment
(define-read-only (get-appointment-payment (appointment-id uint))
    (map-get? appointment-payments { appointment-id: appointment-id })
)

;; Get emergency contact for client
(define-read-only (get-emergency-contact (client-id principal))
    (map-get? emergency-contacts { client-id: client-id })
)
;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-appointments: (- (var-get next-appointment-id) u1),
        total-payments: (- (var-get next-payment-id) u1),
        total-reviews: (- (var-get next-review-id) u1),
        contract-owner: CONTRACT-OWNER
    }
)