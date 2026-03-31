class Api::WebhooksController < ApplicationController
    def payment_update
        transaction = Transaction.find_by(gateway_ref: params[:gateway_ref])

        return head :not_found unless transaction

        TransactionUpdateJob.perform_async(transaction.id, params[:status])
        head :ok
    end
end
