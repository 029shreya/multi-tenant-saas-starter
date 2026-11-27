module Api
  module V1
    class BaseController < ActionController::API
      before_action :authenticate_token!

      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: "Resource not found" }, status: :not_found
      end
      rescue_from CanCan::AccessDenied do
        render json: { error: "Forbidden" }, status: :forbidden
      end
      rescue_from ActiveRecord::RecordInvalid do |error|
        render json: { errors: error.record.errors.full_messages }, status: :unprocessable_content
      end
      rescue_from ActionController::ParameterMissing do |error|
        render json: { error: error.message }, status: :bad_request
      end

      private

      def authenticate_token!
        token = request.authorization.to_s[/\ABearer ([^\s]+)\z/i, 1]
        @user = ApiToken.authenticate(token) if token
        return if @user

        response.set_header("WWW-Authenticate", "Bearer")
        render json: { error: "Valid bearer token required" }, status: :unauthorized
      end

      def render_page(scope)
        page = params[:page].to_s.to_i.clamp(1, 100_000)
        per_page = params.fetch(:per_page, 20).to_s.to_i.clamp(1, 100)
        records = scope.page(page).per(per_page)
        render json: {
          data: records.map { |record| yield record },
          pagination: { page: page, per_page: per_page, total: records.total_count }
        }
      end
    end
  end
end
