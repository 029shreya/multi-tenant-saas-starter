# Customization

## White-label branding

Set `BRAND_NAME="Northstar Studio"` and `MAIL_FROM=no-reply@northstar.example` before starting Rails and Sidekiq. The app name appears in the browser title and the navigation. The mail sender applies to Devise password resets and workspace emails.

Set the accent for a specific workspace and reload its Projects page. The accent controls the workspace mark, links, and primary controls.

```sh
bin/rails runner 'Workspace.find_by!(name: "Acme Studio").update!(accent: "#08745c")'
```

## Custom role permissions

[Ability](../app/models/ability.rb) is shared by the web and API controllers. For a demo where admins can update projects but only owners can delete them, add `cannot :destroy, Project, workspace_id: membership.workspace_id if membership.admin?` directly after the project management rule. Sign in as `admin@example.test` and check that an API `DELETE` for a project in that workspace returns `403`. The browser hides the Delete button using the same action. Re-run the workspace and API tests after a policy change. If you add a new persisted role, update the membership enum, database constraints, and any invitation rules that should assign it.

## Third-party integrations

A script or workflow can retrieve workspace projects through the JWT API. For example, retrieve one page and extract the names of active projects.

```sh
curl -fsS 'http://localhost:3000/api/v1/workspaces/WORKSPACE_ID/projects?per_page=50' \
  -H "Authorization: Bearer $WORKROOM_TOKEN" |
  jq -r '.data[] | select(.status == "active") | .name'
```

Use the workspace ID returned from `GET /api/v1/workspaces` and a token from the [OpenAPI token endpoint](../public/docs/openapi.yaml). For read-only access, invite an integration account as a Member and obtain the token using that account.
