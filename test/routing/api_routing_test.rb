require "test_helper"

class ApiRoutingTest < ActionDispatch::IntegrationTest
  test "routes payments create endpoint" do
    assert_routing(
      { method: "post", path: "/api/payments" },
      { controller: "api/payments", action: "create" }
    )
  end

  test "routes webhooks payment update endpoint" do
    assert_routing(
      { method: "post", path: "/api/webhooks/payment_update" },
      { controller: "api/webhooks", action: "payment_update" }
    )
  end

  test "routes health endpoint" do
    assert_routing(
      { method: "get", path: "/up" },
      { controller: "rails/health", action: "show" }
    )
  end
end