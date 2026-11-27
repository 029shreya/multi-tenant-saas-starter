class Workspace < ApplicationRecord
  has_many :memberships, inverse_of: :workspace
  has_many :users, through: :memberships

  validates :name, presence: true, length: { maximum: 100 }
  validates :accent, format: { with: /\A#[0-9a-f]{6}\z/i }

  def pro?
    subscription_status.in?(%w[active trialing past_due])
  end

  def self.ransackable_attributes(_auth = nil)
    %w[id name subscription_status created_at]
  end

  def self.ransackable_associations(_auth = nil)
    []
  end
end
