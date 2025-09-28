class CreatePayments < ActiveRecord::Migration[8.0]
  def change
    create_table :payments do |t|
      t.string :item
      t.string :amount
      t.string :phone
      t.string :status
      t.datetime :transaction_date
      t.string :mpesa_receipt_number
      t.string :checkout_request_id

      t.timestamps
    end
  end
end
