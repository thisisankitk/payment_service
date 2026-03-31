class Transaction < ApplicationRecord
    enum :status, { pending: 0, completed: 1, failed: 2 }

    validates :order_id, presence: true, uniqueness: true
    validates :amount, presence: true, numericality: { greater_than: 0 }
    validates :idempotency_key, presence: true, uniqueness: true
end
