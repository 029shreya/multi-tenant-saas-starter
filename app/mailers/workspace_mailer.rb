class WorkspaceMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAIL_FROM", "demo@workroom.example") }

  def welcome(workspace, user)
    mail(to: user.email, subject: "Welcome to #{workspace.name}") do |format|
      format.text { render plain: "Your workspace is ready.\n\n#{workspace_url(workspace)}" }
    end
  end

  def invitation(workspace, invite, token)
    mail(to: invite.email, subject: "Join #{workspace.name}") do |format|
      format.text do
        render plain: "You were invited as a #{invite.role}. The link expires in seven days.\n\n#{join_url(token: token)}"
      end
    end
  end

  def invoice(workspace, receipt, owner)
    mail(to: owner.email, subject: "Paid invoice for #{workspace.name}") do |format|
      format.text { render plain: "Your invoice #{receipt.number} has been paid.\n\n#{receipt.hosted_url}" }
    end
  end
end
