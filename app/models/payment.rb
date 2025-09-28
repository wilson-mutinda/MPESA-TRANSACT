class Payment < ApplicationRecord

  # validations
  validates :item, presence: true, if: -> { new_record? || item.present? }
  validates :amount, presence: true, if: -> { new_record? || amount.present? }
  validates :phone, presence: true, if: -> { new_record? || phone.present? }
  validates :status, presence: true, if: -> { new_record? || status.present? }
end
