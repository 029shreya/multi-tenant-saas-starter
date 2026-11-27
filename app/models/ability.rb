class Ability
  include CanCan::Ability

  def initialize(membership)
    return unless membership

    can :read, Workspace, id: membership.workspace_id
    can :read, Project, workspace_id: membership.workspace_id
    return unless membership.owner? || membership.admin?

    can :manage, Project, workspace_id: membership.workspace_id
    can :create, Invitation, workspace_id: membership.workspace_id, role: "member"
    return unless membership.owner?

    can :create, Invitation, workspace_id: membership.workspace_id, role: "admin"
    can :manage_billing, Workspace, id: membership.workspace_id
  end
end
