module Api
  module V1
    class TokensController < BaseController
      skip_before_action :authenticate_token!

      def create
        user = User.find_for_database_authentication(email: params[:email].to_s)
        password = params[:password].to_s
        unless user && user.valid_password?(password) && user.active_for_authentication?
          return render json: { error: "Invalid credentials" }, status: :unauthorized
        end

        response.set_header("Cache-Control", "no-store")
        render json: { access_token: ApiToken.issue(user), token_type: "Bearer", expires_in: ApiToken::LIFETIME.to_i }
      end
    end
  end
end
