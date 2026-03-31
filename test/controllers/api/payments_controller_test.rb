require "test_helper"

class Api::PaymentsControllerTest < ActionDispatch::IntegrationTest
  test "creates a new pending transaction" do
    assert_difference("Transaction.count", 1) do
      post "/api/payments",
           params: { transaction: { order_id: "order-create-1", amount: "49.95" } },
           headers: { "Idempotency-Key" => "idem-key-create-1" }
    end

    assert_response :created

    body = JSON.parse(response.body)
    transaction = Transaction.find(body["id"])

    assert_equal "order-create-1", body["order_id"]
    assert_equal transaction.amount.to_s, body["amount"].to_s
    assert_equal "pending", body["status"]
    assert_match(%r{\Ahttps://payment-gateway\.com/pay/[0-9a-f]{16}\z}, body["payment_url"])
    assert_match(/\A[0-9a-f]{20}\z/, body["gateway_ref"])

    assert_equal "idem-key-create-1", transaction.idempotency_key
    assert_equal "pending", transaction.status
    assert_equal transaction.payment_url, body["payment_url"]
    assert_equal transaction.gateway_ref, body["gateway_ref"]
  end

  test "returns existing transaction for duplicate idempotency key" do
    existing = transactions(:one)

    assert_no_difference("Transaction.count") do
      post "/api/payments",
           params: { transaction: { order_id: "ignored-order", amount: "99.99" } },
           headers: { "Idempotency-Key" => existing.idempotency_key }
    end

    assert_response :ok
    body = JSON.parse(response.body)

    assert_equal existing.id, body["id"]
    assert_equal existing.order_id, body["order_id"]
    assert_equal existing.amount.to_s, body["amount"].to_s
    assert_equal existing.status, body["status"]
    assert_equal existing.payment_url, body["payment_url"]
    assert_equal existing.gateway_ref, body["gateway_ref"]
  end

  test "returns bad request when transaction payload is missing" do
    assert_no_difference("Transaction.count") do
      post "/api/payments", params: {}, headers: { "Idempotency-Key" => "idem-key-missing-payload" }
    end

    assert_response :bad_request
  end

  test "returns unprocessable entity when transaction attributes are invalid" do
    assert_no_difference("Transaction.count") do
      post "/api/payments",
           params: { transaction: { order_id: "order-invalid-amount", amount: "0" } },
           headers: { "Idempotency-Key" => "idem-key-invalid-amount" }
    end

    assert_response :unprocessable_entity
  end

  test "returns unprocessable entity when idempotency key header is missing" do
    assert_no_difference("Transaction.count") do
      post "/api/payments", params: { transaction: { order_id: "order-missing-idempotency", amount: "15.25" } }
    end

    assert_response :unprocessable_entity
  end

  test "returns unprocessable entity for duplicate order id" do
    existing = transactions(:one)

    assert_no_difference("Transaction.count") do
      post "/api/payments",
           params: { transaction: { order_id: existing.order_id, amount: "45.00" } },
           headers: { "Idempotency-Key" => "idem-duplicate-order" }
    end

    assert_response :unprocessable_entity
  end
end
