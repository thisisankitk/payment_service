class TransactionUpdateJob
    include Sidekiq::Worker

    def perform(transaction_id, status)
        transaction = Transaction.find(transaction_id)

        return unless transaction.pending?

        case status
        when "completed"
            transaction.update(status: "completed")
            publish_transaction_success_event(transaction)
        when "failed"
            transaction.update(status: "failed")
            publish_transaction_failure_event(transaction)
        end
    end

    def publish_transaction_success_event(transaction)
        Rails.logger.info "Transaction #{transaction.id} completed successfully."
    end

    def publish_transaction_failure_event(transaction)
        Rails.logger.info "Transaction #{transaction.id} failed."
    end
end