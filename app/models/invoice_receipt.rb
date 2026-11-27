class InvoiceReceipt < ApplicationRecord
  acts_as_tenant :workspace
end
