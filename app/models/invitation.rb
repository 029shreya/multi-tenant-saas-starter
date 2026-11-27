class Invitation < ApplicationRecord
  acts_as_tenant :workspace

  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }
  validates :role, inclusion: { in: %w[admin member] }

  def self.for_token!(token)
    raise ActiveRecord::RecordNotFound unless token.is_a?(String) && token.present? && token.bytesize <= 128

    digest = Digest::SHA256.hexdigest(token)
    ActsAsTenant.without_tenant { find_by!(token_digest: digest) }
  end

  def open?
    accepted_at.nil? && expires_at.future?
  end

  def accept!(user:, credentials:)
    with_lock do
      raise ActiveRecord::RecordNotFound unless open?
      user ||= User.create!(credentials.merge(email: email))
      raise CanCan::AccessDenied unless user.email == email

      workspace.memberships.find_or_create_by!(user: user) { |membership| membership.role = role }
      update!(accepted_at: Time.current)
      user
    end
  end
end
