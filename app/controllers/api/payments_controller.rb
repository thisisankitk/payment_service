class Api::PaymentsController < ApplicationController
    def create
        idempotency_key = request.headers["Idempotency-Key"]

        transaction = Transaction.find_by(idempotency_key: idempotency_key)

        if transaction
            render json: transaction_response(transaction), status: :ok
            return
        end

        transaction = Transaction.create!(transaction_params.merge(status: :pending))

        response = FakePaymentGatewayService.new(transaction).create_payment

        transaction.update!(
            payment_url: response[:payment_url],
            gateway_ref: response[:gateway_ref]
        )

        render json: transaction_response(transaction), status: :created
    end

    def transaction_params
        params.require(:transaction).permit(:order_id, :amount).merge(idempotency_key: request.headers["Idempotency-Key"])
    end

    def transaction_response(transaction)
        {
            id: transaction.id,
            order_id: transaction.order_id,
            amount: transaction.amount,
            status: transaction.status,
            payment_url: transaction.payment_url,
            gateway_ref: transaction.gateway_ref
        }
    end
end
