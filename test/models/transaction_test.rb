require "test_helper"

class TransactionTest < ActiveSupport::TestCase
  test "fixture transaction is valid" do
    assert transactions(:one).valid?
  end

  test "is invalid without order_id" do
    transaction = build_transaction(order_id: nil)

    assert_not transaction.valid?
    assert_includes transaction.errors[:order_id], "can't be blank"
  end

  test "is invalid with duplicate order_id" do
    transaction = build_transaction(order_id: transactions(:one).order_id)

    assert_not transaction.valid?
    assert_includes transaction.errors[:order_id], "has already been taken"
  end

  test "is invalid without amount" do
    transaction = build_transaction(amount: nil)

    assert_not transaction.valid?
    assert_includes transaction.errors[:amount], "can't be blank"
  end

  test "is invalid when amount is not greater than zero" do
    transaction = build_transaction(amount: 0)

    assert_not transaction.valid?
    assert_includes transaction.errors[:amount], "must be greater than 0"
  end

  test "is invalid without idempotency_key" do
    transaction = build_transaction(idempotency_key: nil)

    assert_not transaction.valid?
    assert_includes transaction.errors[:idempotency_key], "can't be blank"
  end

  test "is invalid with duplicate idempotency_key" do
    transaction = build_transaction(idempotency_key: transactions(:one).idempotency_key)

    assert_not transaction.valid?
    assert_includes transaction.errors[:idempotency_key], "has already been taken"
  end

  test "supports enum status helpers" do
    transaction = build_transaction(status: :pending)

    assert transaction.pending?

    transaction.status = :completed
    assert transaction.completed?
    assert_not transaction.pending?

    transaction.status = :failed
    assert transaction.failed?
  end

  private

  def build_transaction(attrs = {})
    defaults = {
      order_id: "order-#{SecureRandom.hex(4)}",
      amount: 10.50,
      idempotency_key: "idem-#{SecureRandom.hex(4)}",
      status: :pending
    }

    Transaction.new(defaults.merge(attrs))
  end
end
