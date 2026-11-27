class ApiToken
  ISSUER = "workroom-api"
  AUDIENCE = "workroom-v1"
  LIFETIME = 1.hour

  def self.issue(user)
    JWT.encode(
      { sub: user.id.to_s, iss: ISSUER, aud: AUDIENCE, exp: LIFETIME.from_now.to_i, ver: password_version(user) },
      key, "HS256"
    )
  end

  def self.authenticate(token)
    claims, = JWT.decode(
      token, key, true,
      algorithm: "HS256", iss: ISSUER, aud: AUDIENCE, verify_iss: true, verify_aud: true,
      required_claims: %w[sub exp ver]
    )
    user = User.find_by(id: claims.fetch("sub"))
    user if user&.active_for_authentication? &&
      ActiveSupport::SecurityUtils.secure_compare(password_version(user), claims.fetch("ver").to_s)
  rescue JWT::DecodeError
    nil
  end

  def self.password_version(user)
    OpenSSL::HMAC.hexdigest("SHA256", key, user.encrypted_password)
  end
  private_class_method :password_version

  def self.key
    Rails.application.key_generator.generate_key("workroom-api-token", 32)
  end
  private_class_method :key
end
