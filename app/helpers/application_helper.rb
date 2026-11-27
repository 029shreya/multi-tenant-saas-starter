module ApplicationHelper
  def workspace_navigation
    return [] unless @membership

    items = [["Projects", workspace_path(@workspace)], ["Team", workspace_team_path(@workspace)]]
    items << ["Billing", workspace_billing_path(@workspace)] if current_ability.can?(:manage_billing, @workspace)
    items
  end
end
