class ApplicationController < ActionController::Base
  rescue_from CanCan::AccessDenied do
    render plain: "You do not have permission to do that.", status: :forbidden
  end

  def require_super_admin!
    authenticate_user!
    raise CanCan::AccessDenied unless current_user&.super_admin?
  end
end
