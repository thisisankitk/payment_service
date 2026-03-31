# Payment Service

Payment Service is a Rails API-only application that simulates an external payment provider workflow:

1. Create a transaction and generate a payment URL.
2. Receive an asynchronous webhook update from the payment gateway.
3. Update transaction status in a Sidekiq background job.

The project is intentionally minimal and focused on payment flow behavior, idempotency, and webhook-driven state updates.

## Detailed Analysis

### Request Flow

#### 1) Create transaction: POST /api/payments

- Reads the `Idempotency-Key` request header.
- Checks if a transaction with that idempotency key already exists.
- If found, returns existing transaction (`200 OK`).
- If not found, creates a new transaction with status `pending`, calls a fake gateway service, and stores:
	- `payment_url`
	- `gateway_ref`
- Returns created transaction (`201 Created`).

#### 2) Webhook update: POST /api/webhooks/payment_update

- Finds transaction by `gateway_ref`.
- Returns `404 Not Found` if no transaction exists.
- Enqueues `TransactionUpdateJob` with transaction id and status.
- Returns `200 OK` immediately.

#### 3) Background processing: TransactionUpdateJob

- Loads transaction by id.
- Only updates records that are currently `pending`.
- Supported transitions:
	- `completed` -> marks transaction completed and logs success.
	- `failed` -> marks transaction failed and logs failure.
- Unknown status values are ignored.

### Data Model

`Transaction` fields:

- `order_id` (unique, required)
- `amount` (required, numeric, must be > 0)
- `idempotency_key` (unique, required)
- `status` enum (`pending`, `completed`, `failed`)
- `payment_url`
- `gateway_ref`
- timestamps

### Current Strengths

- Idempotency implemented at API level and DB uniqueness level.
- Clear status enum and deterministic update rules.
- Async webhook handling with Sidekiq.
- Good test coverage for controllers, model validations, job behavior, service format, and routing.

### Current Gaps and Improvement Opportunities

- Webhook endpoint has no signature verification yet (high priority security improvement).
- Create payment flow uses read-then-create pattern and can be improved for concurrency safety.
- DB schema can be hardened with stricter null constraints and decimal precision/scale for amount.
- Error payload format can be standardized for better client integration.

## Tech Stack

- Ruby on Rails 8.1 (API mode)
- PostgreSQL
- Sidekiq + Redis
- Minitest

## Prerequisites

- Ruby 3.2.3 (from `.ruby-version`)
- PostgreSQL running locally
- Redis running locally (required for webhook enqueue/Sidekiq)
- Bundler

## Setup and Run

### 1) Install dependencies

```bash
bundle install
```

### 2) Prepare database

```bash
bin/rails db:prepare
```

### 3) Start Rails API server

```bash
bin/rails server
```

Server runs at http://localhost:3000

### 4) Start Sidekiq worker (in another terminal)

```bash
bundle exec sidekiq
```

## API Usage

### Health check

```bash
curl http://localhost:3000/up
```

### Create transaction

Required:

- Header: `Idempotency-Key`
- Body params:
	- `transaction[order_id]`
	- `transaction[amount]`

Example request (form-encoded):

```bash
curl -X POST http://localhost:3000/api/payments \
	-H "Idempotency-Key: abc123" \
	-d "transaction[order_id]=1&transaction[amount]=100"
```

Typical success response (`201 Created`):

```json
{
	"id": 12,
	"order_id": "1",
	"amount": "100.0",
	"status": "pending",
	"payment_url": "https://payment-gateway.com/pay/7a5d8c4e81f32b10",
	"gateway_ref": "19610d0cabc95cf4630b"
}
```

If the same `Idempotency-Key` is sent again, API returns the existing transaction (`200 OK`) and does not create a duplicate row.

### Send webhook update

Required body params:

- `gateway_ref`
- `status` (`completed` or `failed`)

Example request:

```bash
curl -X POST http://localhost:3000/api/webhooks/payment_update \
	-d "gateway_ref=19610d0cabc95cf4630b&status=completed"
```

Response behavior:

- `200 OK` when transaction exists and job is enqueued.
- `404 Not Found` when `gateway_ref` does not match any transaction.

## Testing

Run full test suite:

```bash
bin/rails test
```

Current suite covers:

- Payments controller behavior and validation paths
- Webhook controller enqueue behavior
- Transaction model validations and enum behavior
- Transaction update job transitions and logging
- Gateway service output format
- Route mappings

## Quick End-to-End Local Demo

1. Create a payment.
2. Copy the `gateway_ref` from response.
3. Send webhook update with that `gateway_ref`.
4. Verify transaction status changed in database.

Example check in Rails console:

```bash
bin/rails console
```

```ruby
Transaction.order(created_at: :desc).first
```

## Notes

- `FakePaymentGatewayService` is a simulator. Replace it with a real gateway adapter in production.
- For production-grade webhooks, add signature verification, timestamp checks, and replay protection.
