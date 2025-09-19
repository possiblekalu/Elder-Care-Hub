# Smart Elderly Care Coordination Contract

## Overview

The Smart Elderly Care Coordination Contract is a Stacks blockchain smart contract designed to manage scheduling, payments, and coordination for elderly care services. This contract facilitates connections between elderly clients and care providers while ensuring secure payment processing and service quality through a rating system.

## Features

- **Care Provider Registration**: Healthcare providers can register with their specialties and hourly rates
- **Client Profile Management**: Elderly clients can create profiles with medical conditions and service preferences
- **Appointment Scheduling**: Secure booking system for care appointments
- **Payment Processing**: Automated payment handling with STX transfers
- **Emergency Contact System**: Designated contacts can make payments and manage appointments
- **Review and Rating System**: Quality assurance through client feedback
- **Provider Verification**: Admin verification system for care providers

## Service Types

The contract supports six types of care services:

1. **Medical Care** (SERVICE-MEDICAL = 1)
2. **Companionship** (SERVICE-COMPANIONSHIP = 2)
3. **Housekeeping** (SERVICE-HOUSEKEEPING = 3)
4. **Meal Preparation** (SERVICE-MEAL-PREPARATION = 4)
5. **Transportation** (SERVICE-TRANSPORTATION = 5)
6. **Personal Care** (SERVICE-PERSONAL-CARE = 6)

## Appointment Status

- **Scheduled** (STATUS-SCHEDULED = 1)
- **In Progress** (STATUS-IN-PROGRESS = 2)
- **Completed** (STATUS-COMPLETED = 3)
- **Cancelled** (STATUS-CANCELLED = 4)

## Core Functions

### Provider Functions

#### `register-care-provider`
```clarity
(register-care-provider (name (string-ascii 100)) (specialties (list 10 uint)) (hourly-rate uint))
```
Registers a new care provider with their name, specialties, and hourly rate.

#### `update-provider-rate`
```clarity
(update-provider-rate (new-rate uint))
```
Allows providers to update their hourly rates.

#### `verify-provider`
```clarity
(verify-provider (provider-id principal))
```
Admin-only function to verify care providers.

### Client Functions

#### `register-elderly-client`
```clarity
(register-elderly-client (name (string-ascii 100)) (emergency-contact principal) (medical-conditions (string-ascii 500)) (preferred-services (list 10 uint)))
```
Registers an elderly client with profile information and emergency contact.

#### `update-emergency-contact`
```clarity
(update-emergency-contact (new-contact principal))
```
Updates the emergency contact for a client.

### Appointment Functions

#### `schedule-appointment`
```clarity
(schedule-appointment (provider-id principal) (service-type uint) (scheduled-time uint) (duration-hours uint) (special-instructions (string-ascii 200)))
```
Schedules a new care appointment.

#### `cancel-appointment`
```clarity
(cancel-appointment (appointment-id uint))
```
Cancels a scheduled appointment. Can be called by either client or provider.

#### `update-appointment-status`
```clarity
(update-appointment-status (appointment-id uint) (new-status uint))
```
Updates appointment status. Only callable by the assigned provider.

### Payment Functions

#### `process-payment`
```clarity
(process-payment (appointment-id uint))
```
Processes payment for a completed appointment. Transfers STX from client to provider.

#### `emergency-payment`
```clarity
(emergency-payment (appointment-id uint) (client-id principal))
```
Allows emergency contacts to make payments on behalf of clients.

### Review Functions

#### `submit-review`
```clarity
(submit-review (appointment-id uint) (rating uint) (review-text (string-ascii 300)))
```
Submits a review and rating for a completed service. Updates provider's overall rating.

## Query Functions

### `get-provider-info`
```clarity
(get-provider-info (provider-id principal))
```
Returns provider information including name, specialties, rates, and ratings.

### `get-client-profile`
```clarity
(get-client-profile (client-id principal))
```
Returns client profile information.

### `get-appointment-details`
```clarity
(get-appointment-details (appointment-id uint))
```
Returns detailed information about a specific appointment.

### `get-payment-info`
```clarity
(get-payment-info (payment-id uint))
```
Returns payment transaction details.

### `get-service-review`
```clarity
(get-service-review (review-id uint))
```
Returns review and rating information.

### `get-emergency-contact`
```clarity
(get-emergency-contact (client-id principal))
```
Returns the emergency contact for a specific client.

### `get-contract-stats`
```clarity
(get-contract-stats)
```
Returns overall contract statistics including total appointments, payments, and reviews.

## Error Codes

- **ERR-UNAUTHORIZED-ACCESS (100)**: Caller not authorized for this action
- **ERR-INVALID-CARE-PROVIDER (101)**: Provider not found or invalid
- **ERR-INVALID-SERVICE-TYPE (102)**: Service type not supported
- **ERR-APPOINTMENT-NOT-FOUND (103)**: Appointment does not exist
- **ERR-APPOINTMENT-ALREADY-EXISTS (104)**: Appointment ID already in use
- **ERR-INSUFFICIENT-FUNDS (105)**: Not enough STX for payment
- **ERR-INVALID-TIMESTAMP (106)**: Timestamp is not in the future
- **ERR-APPOINTMENT-CANNOT-BE-CANCELLED (107)**: Appointment in wrong state for cancellation
- **ERR-INVALID-RATING (108)**: Rating must be between 1-5
- **ERR-PAYMENT-ALREADY-PROCESSED (109)**: Payment has already been made
- **ERR-SERVICE-NOT-COMPLETED (110)**: Service must be completed before review

## Usage Examples

### Registering as a Care Provider
```clarity
(contract-call? .elderly-care-contract register-care-provider 
    "Dr. Jane Smith" 
    (list u1 u6)  ;; Medical and Personal Care
    u50)          ;; 50 STX per hour
```

### Registering as an Elderly Client
```clarity
(contract-call? .elderly-care-contract register-elderly-client
    "John Doe"
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Emergency contact
    "Diabetes, High Blood Pressure"
    (list u1 u2 u4))  ;; Prefers Medical, Companionship, Meal Prep
```

### Scheduling an Appointment
```clarity
(contract-call? .elderly-care-contract schedule-appointment
    'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KX0RYH5PM00  ;; Provider
    u1            ;; Medical service
    u1000         ;; Future block height
    u2            ;; 2 hours
    "Regular checkup needed")
```

### Processing Payment
```clarity
(contract-call? .elderly-care-contract process-payment u1)
```

### Submitting a Review
```clarity
(contract-call? .elderly-care-contract submit-review
    u1            ;; Appointment ID
    u5            ;; 5-star rating
    "Excellent care provided, very professional")
```

## Security Features

- **Authorization Checks**: All functions verify caller permissions
- **Input Validation**: Service types, ratings, and timestamps are validated
- **Payment Security**: STX transfers are atomic and verified
- **Emergency Access**: Designated contacts can act on behalf of clients
- **Provider Verification**: Admin approval system for care providers

## Development

### Prerequisites
- Stacks blockchain development environment
- Clarity smart contract toolkit

### Deployment
1. Compile the contract using Clarity tools
2. Deploy to Stacks testnet for testing
3. Deploy to mainnet for production use