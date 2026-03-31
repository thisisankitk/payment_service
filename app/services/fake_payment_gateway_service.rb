class FakePaymentGatewayService
    def initialize(transaction)
        @transaction = transaction
    end

    def create_payment
        {
            payment_url: "https://payment-gateway.com/pay/#{SecureRandom.hex(8)}",
            gateway_ref: SecureRandom.hex(10)
        }
    end
end