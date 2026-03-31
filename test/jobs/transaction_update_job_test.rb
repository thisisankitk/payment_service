require "test_helper"
require "stringio"

class TransactionUpdateJobTest < ActiveSupport::TestCase
  test "marks pending transaction completed" do
    transaction = transactions(:pending_one)
    TransactionUpdateJob.new.perform(transaction.id, "completed")

    assert_equal "completed", transaction.reload.status
  end

  test "marks pending transaction failed" do
    transaction = transactions(:pending_one)
    TransactionUpdateJob.new.perform(transaction.id, "failed")

    assert_equal "failed", transaction.reload.status
  end

  test "ignores updates for non pending transactions" do
    transaction = transactions(:one)
    TransactionUpdateJob.new.perform(transaction.id, "completed")

    assert_equal "completed", transaction.reload.status
  end

  test "does nothing for unknown status values" do
    transaction = transactions(:pending_one)
    TransactionUpdateJob.new.perform(transaction.id, "processing")

    assert_equal "pending", transaction.reload.status
  end

  test "raises when transaction does not exist" do
    assert_raises(ActiveRecord::RecordNotFound) do
      TransactionUpdateJob.new.perform(-1, "completed")
    end
  end

  test "logs success event message" do
    transaction = transactions(:one)
    output = StringIO.new
    logger = ActiveSupport::Logger.new(output)
    previous_logger = Rails.logger

    begin
      Rails.logger = logger
      TransactionUpdateJob.new.publish_transaction_success_event(transaction)
    ensure
      Rails.logger = previous_logger
    end

    assert_includes output.string, "Transaction #{transaction.id} completed successfully."
  end

  test "logs failure event message" do
    transaction = transactions(:two)
    output = StringIO.new
    logger = ActiveSupport::Logger.new(output)
    previous_logger = Rails.logger

    begin
      Rails.logger = logger
      TransactionUpdateJob.new.publish_transaction_failure_event(transaction)
    ensure
      Rails.logger = previous_logger
    end

    assert_includes output.string, "Transaction #{transaction.id} failed."
  end
end