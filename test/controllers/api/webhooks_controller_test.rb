require "test_helper"
require "sidekiq/testing"

Sidekiq::Testing.fake!

class Api::WebhooksControllerTest < ActionDispatch::IntegrationTest
  setup do
    TransactionUpdateJob.clear
  end

  teardown do
    TransactionUpdateJob.clear
  end

  test "returns not found when gateway reference does not exist" do
    assert_no_difference("TransactionUpdateJob.jobs.size") do
      post "/api/webhooks/payment_update", params: { gateway_ref: "missing-ref", status: "completed" }
    end

    assert_response :not_found
  end

  test "enqueues transaction update job when transaction exists" do
    transaction = transactions(:pending_one)

    assert_difference("TransactionUpdateJob.jobs.size", 1) do
      post "/api/webhooks/payment_update", params: { gateway_ref: transaction.gateway_ref, status: "completed" }
    end

    assert_response :ok
    assert_equal [transaction.id, "completed"], TransactionUpdateJob.jobs.last["args"]
  end

  test "passes nil status to job when webhook status is omitted" do
    transaction = transactions(:pending_one)

    assert_difference("TransactionUpdateJob.jobs.size", 1) do
      post "/api/webhooks/payment_update", params: { gateway_ref: transaction.gateway_ref }
    end

    assert_response :ok
    assert_equal [transaction.id, nil], TransactionUpdateJob.jobs.last["args"]
  end
end
