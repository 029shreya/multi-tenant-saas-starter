ActiveAdmin.setup do |config|
  config.site_title = "Workroom Operations"
  config.authentication_method = :require_super_admin!
  config.current_user_method = :current_user
  config.logout_link_path = :destroy_user_session_path
  config.logout_link_method = :delete
  config.comments = false
  config.batch_actions = false
end
