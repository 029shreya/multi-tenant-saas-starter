class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :recoverable, :validatable

  has_many :memberships, inverse_of: :user
  has_many :workspaces, through: :memberships

  validate :password_fits_bcrypt

  def valid_password?(candidate)
    candidate.is_a?(String) && candidate.bytesize <= 72 && super
  end

  def self.ransackable_attributes(_auth = nil)
    %w[id email super_admin created_at]
  end

  def self.ransackable_associations(_auth = nil)
    []
  end

  private

  def password_fits_bcrypt
    errors.add(:password, "must fit in 72 bytes") if password && password.bytesize > 72
  end
end
