class CreateTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :transactions do |t|
      t.string :order_id
      t.decimal :amount
      t.string :idempotency_key
      t.integer :status
      t.string :payment_url
      t.string :gateway_ref

      t.timestamps
    end

    add_index :transactions, :order_id, unique: true
    add_index :transactions, :idempotency_key, unique: true
  end
end
