class Project < ApplicationRecord
  acts_as_tenant :workspace

  enum :status, { planned: "planned", active: "active", done: "done" }, validate: true
  validates :name, presence: true, length: { maximum: 120 }
  validates :description, length: { maximum: 2000 }
end
