# Workroom · Multi-tenant SaaS Starter

A standalone Rails backend with a browser demo. Signup creates a workspace and its owner atomically. Users can join other workspaces by invitation. Each request checks membership before accessing workspace projects. Free workspaces can upgrade to Pro through Stripe test Checkout and manage or cancel the subscription in Stripe’s customer portal.

## Screenshots

**Projects** · An owner can organize workspace projects by status.

![Owner’s project dashboard showing three demo projects](docs/screenshots/projects.png)

**Team** · Owners can invite admins and members.

![Workspace team showing the three roles and the owner’s invitation form](docs/screenshots/team.png)

[Workspace signup screenshot](docs/screenshots/signup.png)

## Architecture

```mermaid
flowchart LR
    Browser -->|Devise session| Rails
    Client[API client] -->|JWT bearer| Rails
    Rails -->|Membership and CanCanCan| Scope[Workspace context]
    Scope -->|acts_as_tenant| DB[(Rails database)]
    Rails -->|Super-admin check| AA[ActiveAdmin]
    AA -->|Read-only tenant and user directory| DB
    Rails -->|Checkout and customer portal| Stripe
    Stripe -->|Signed webhooks| Rails
    Rails -->|Email jobs| Redis
    Redis --> Sidekiq
    Sidekiq -->|Scoped records| DB
    Sidekiq --> Mail[Action Mailer]
```

Users and memberships are shared identity records. Workspace data carries a workspace foreign key. `acts_as_tenant` requires a workspace context for projects, invitations, and invoice receipts. Web requests establish that context from the signed-in user’s membership. API requests validate the JWT and then check the caller’s current membership. Invitation acceptance resolves a hashed, expiring token and checks the invited email before adding membership. [acts_as_tenant documentation](https://github.com/ErwinM/acts_as_tenant)

| Role | Permissions |
| --- | --- |
| Owner | View team, manage projects, invite admins and members, manage billing |
| Admin | View team, manage projects, invite members |
| Member | Read projects and view team |
| Super admin | View the global workspace and user directories under `/admin`. Workspace access still requires membership. |

## Local setup

You’ll need Ruby 3.2.2 or a compatible newer Ruby, Bundler 2.5.23, Redis 6.2 or later, and a C/C++ toolchain for native gems. The default development and test database is SQLite. Set `DATABASE_URL` for PostgreSQL in production.

```sh
bundle install
bin/rails db:prepare
redis-server
```

Run the web server and worker in separate terminals from this directory. If you create `.env` from `.env.example`, load it in **each** terminal with `set -a; . ./.env; set +a` before starting the process.

```sh
bin/rails server
```

```sh
bundle exec sidekiq -C config/sidekiq.yml
```

1. Open [http://localhost:3000/users/sign_up](http://localhost:3000/users/sign_up) and create a workspace.
2. Create a project and invite a teammate from **Team**. Development emails are written to `tmp/mail/`. Open the link in a signed-out browser for a new invitee, or sign in with the invited email for an existing user.
3. Use **Forgot your password?** on the login page and open the link from `tmp/mail/`.
4. To see the demo screenshots’ records, optionally seed the three development accounts and sample projects.

```sh
SEED_DEMO=1 DEMO_PASSWORD='choose-a-local-password' bin/rails db:seed
```

The seeded email addresses are `owner@example.test`, `admin@example.test`, and `member@example.test`. Each uses the password you supplied when initially seeded.

To provision the read-only operations panel, promote an existing account explicitly and sign in as that account before opening `/admin`.

```sh
SUPER_ADMIN_EMAIL='owner@example.test' bin/rails runner 'User.find_by!(email: ENV.fetch("SUPER_ADMIN_EMAIL")).update!(super_admin: true)'
```

## Stripe test billing

1. In Stripe test mode, create a recurring Pro price. Set `STRIPE_SECRET_KEY` to the test secret key and `STRIPE_PRO_PRICE_ID` to the price ID.
2. Enable subscription cancellation in the [Stripe customer portal configuration](https://dashboard.stripe.com/test/settings/billing/portal). Select immediate or end-of-period cancellation according to the demo you want to run.
3. Forward events with the Stripe CLI. Set `STRIPE_WEBHOOK_SECRET` to the signing secret it prints and restart the Rails processes with all three variables loaded.

   ```sh
   stripe listen --events customer.subscription.created,customer.subscription.updated,customer.subscription.deleted,invoice.paid \
     --forward-to http://localhost:3000/webhooks/stripe
   ```

4. As a workspace owner, open **Billing**, choose **Upgrade to Pro**, and complete Checkout with Stripe test card `4242 4242 4242 4242`, a future expiry, and any three-digit CVC. The subscription webhook updates the current plan. A paid, nonzero invoice queues an owner email.
5. Select **Open billing portal** to cancel. Free becomes the current plan when Stripe ends the subscription. End-of-period cancellation keeps Pro through the paid period.

Checkout and Portal are hosted by Stripe. The application accepts only test credentials and ignores live-mode webhook events. [Stripe Checkout subscription guide](https://docs.stripe.com/payments/checkout/build-subscriptions) · [Stripe customer portal guide](https://docs.stripe.com/customer-management) · [Stripe testing cards](https://docs.stripe.com/testing)

### Anonymous sandbox for local testing

Stripe CLI can provision a seven-day test sandbox using an email address, with no account registration. Install the CLI and create the sandbox from a CLI profile that has no active Stripe login. Use the `rkcs_test_…` secret key it prints as `STRIPE_SECRET_KEY`. [Stripe CLI sandbox reference](https://docs.stripe.com/cli/sandbox.md)

```sh
stripe sandbox create --email you@example.com
stripe prices create \
  -d 'product_data[name]=Workroom Pro' \
  -d currency=usd -d unit_amount=1500 \
  -d 'recurring[interval]=month'
```

The sample command creates a USD 15 monthly test price. Copy the `price_…` ID into `STRIPE_PRO_PRICE_ID`. Run the webhook listener above using the same CLI profile, set `STRIPE_WEBHOOK_SECRET` to its `whsec_…` value, then restart Rails with your `.env` loaded.

For cancellation in an anonymous sandbox, create a portal configuration and copy its `bpc_…` ID into `STRIPE_PORTAL_CONFIGURATION_ID` in `.env`. This example enables immediate cancellation and invoice history. Restart Rails after saving the ID.

```sh
stripe billing_portal configurations create \
  -d 'features[subscription_cancel][enabled]=true' \
  -d 'features[subscription_cancel][mode]=immediately' \
  -d 'features[invoice_history][enabled]=true'
```

## REST API

Import [the OpenAPI 3 document](public/docs/openapi.yaml) into Swagger Editor or Postman. With the app running, Rails also serves it at `/docs/openapi.yaml`. Signup and password recovery use the browser forms.

```sh
curl -s http://localhost:3000/api/v1/token \
  -H 'Content-Type: application/json' \
  -d '{"email":"owner@example.test","password":"your-local-password"}'

curl -s http://localhost:3000/api/v1/workspaces \
  -H 'Authorization: Bearer YOUR_ACCESS_TOKEN'

curl -s 'http://localhost:3000/api/v1/workspaces/WORKSPACE_ID/projects?page=1&per_page=20' \
  -H 'Authorization: Bearer YOUR_ACCESS_TOKEN'
```

List responses contain `data` and `pagination`. Tokens expire after one hour and stop working when the account password changes.

## Verification and deployment configuration

Run `bin/rails test`. The suite covers browser signup and password recovery, cross-workspace isolation, project API permissions, invite acceptance, global admin access, and signed Stripe webhooks. It uses a fake Sidekiq queue and stubs Stripe’s subscription lookup.

For production, set `APP_URL` to the public HTTPS origin, `SECRET_KEY_BASE` to a durable secret, `DATABASE_URL` to PostgreSQL, and `REDIS_URL` to the worker’s Redis instance. Configure `MAIL_FROM`, `SMTP_HOST`, `SMTP_PORT`, and any SMTP credentials. Compile ActiveAdmin assets with `bin/rails assets:precompile` in the production environment.

## What we can customize

- **White-label branding** through the app name, mail sender, and workspace accent color.
- **Custom role permissions** through the shared browser and API policy.
- **Third-party integrations** through the documented bearer-token Projects API.

[Customization walkthroughs](docs/CUSTOMIZATION.md)
