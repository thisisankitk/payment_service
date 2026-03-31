require "test_helper"

class FakePaymentGatewayServiceTest < ActiveSupport::TestCase
  test "returns payment url and gateway ref in expected format" do
    transaction = transactions(:pending_one)
    service = FakePaymentGatewayService.new(transaction)

    response = service.create_payment

    assert_match(%r{\Ahttps://payment-gateway\.com/pay/[0-9a-f]{16}\z}, response[:payment_url])
    assert_match(/\A[0-9a-f]{20}\z/, response[:gateway_ref])
  end

  test "returns required keys" do
    response = FakePaymentGatewayService.new(transactions(:one)).create_payment

    assert_includes response.keys, :payment_url
    assert_includes response.keys, :gateway_ref
    assert_match(%r{\Ahttps://payment-gateway\.com/pay/[0-9a-f]{16}\z}, response[:payment_url])
    assert_match(/\A[0-9a-f]{20}\z/, response[:gateway_ref])
  end

  test "generates distinct values across calls" do
    service = FakePaymentGatewayService.new(transactions(:one))

    first = service.create_payment
    second = service.create_payment

    assert_not_equal first[:payment_url], second[:payment_url]
    assert_not_equal first[:gateway_ref], second[:gateway_ref]
  end
end