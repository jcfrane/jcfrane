# Running JC Frane on Cloudflare

The [Cloudflare site](https://jcfrane.cj5g44dwv8.workers.dev/) runs the Rails application in this repo. The [CMS](https://jcfrane.cj5g44dwv8.workers.dev/admin/sign-in) starts locked. This deployment leaves the DNS records for `jcfrane.com` and `www` alone. It does not import content or users from Laravel Cloud. The Worker adds `X-Robots-Tag: noindex` on the workers.dev hostname.

## What runs where

| Component | Responsibility |
| --- | --- |
| [Worker](worker.mjs) `jcfrane` | Checks traffic, verifies Turnstile and serves cached responses. Routes cache misses to a single Durable Object per release with an Asia Pacific location hint. |
| `RailsApp` | Starts an amd64 [Rails image](../Dockerfile) from Cloudflare's registry on demand. Runs Puma on port 3000 with 0.5 vCPU, 768 MiB RAM and 2 GB disk. Sleeps after 60 seconds of inactivity. The first visit after sleep can take several seconds. |
| D1 `jcfrane-production` | Holds the authoritative CMS records, sessions, image metadata and revision. The `DB` binding uses the [SQL migrations](../db/d1). |
| R2 `jcfrane-production` | Stores original files and tracked variants privately. Rails serves signed Active Storage proxy URLs through the `UPLOADS` binding. |

The [Wrangler configuration](../wrangler.jsonc) names the resources. The container has outbound Internet access disabled. Cloudflare intercepts its requests to `storage.internal` and calls the private [storage entrypoint](storage.mjs). The public Worker has no route to that entrypoint. Rails receives no deployment token or bucket keys.

### How Rails uses D1

[CloudflareDatabase](../lib/cloudflare_database.rb) serializes dynamic requests in one Puma process. It loads a disposable SQLite copy from D1 on first use and checks the revision before subsequent requests. SQLite triggers journal row changes inside Rails transactions. Before returning success, the middleware commits the journal and ID counters in a single D1 batch guarded by the previous revision. A stale save returns HTTP 409. Reload before trying again.

This fits a small, single-editor site. A cold start reads every CMS row, including post bodies and sessions. Keep large files in R2. Monitor snapshot size, cold starts and query counts as content grows. Keep one Puma process, run jobs inline, and avoid console writes to the disposable database. File uploads and SQL commits are separate. A failed save can leave an orphan file. Deletions run only after the corresponding D1 commit.

When changing the schema, add a numbered SQL file under `db/d1` as well as the Rails migration for local PostgreSQL. Keep migrations compatible with the prior release. Add new table names to [storage.mjs](storage.mjs). Direct D1 changes also need a fresh `cms_state.revision` so warm containers reload. Never run the development seeds on production.

## Releases and secrets

[GitHub Actions](../.github/workflows/ci.yml) runs Rails checks, the Compose smoke test, Worker tests, local D1 migrations and a production image dry run. Pull requests stop there. A passing push to `main` or manual run on `main` can deploy. The production environment permits only that branch. A serial deploy job checks the current branch tip, runs [deploy.sh](deploy.sh) and then [verify.sh](verify.sh).

Wrangler applies outstanding D1 migrations, builds and pushes the container image and publishes the Worker with a 12-character commit tag. The health check at `/up` returns the tag in `X-Release`. The verification step also requests public content from Rails and checks that the sign-in form includes Turnstile and rejects an empty proof. A failed check after publication needs investigation because the release may already be serving.

* The GitHub `production` environment holds `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN` and `TURNSTILE_SECRET`. Keep all three out of source, artifacts and logs.
* The deployment token expires **April 2, 2027**. Before expiry, create a replacement with Individual Workers Editor on `jcfrane`, Workers Containers Write and D1 Write. The last two permissions cover the account. Replace the GitHub secret, verify a release, then revoke the old token. The live site keeps running if the deployment token expires.
* The first release generates `SECRET_KEY_BASE` and stores it as a Worker secret. Later releases preserve it. Rotating it invalidates sessions and existing signed file links. Protect it during any infrastructure move.
* For a fresh account, provision Workers Paid and R2, create the D1 database, private Standard bucket, managed Turnstile widget and named Worker before issuing a scoped token. Update the IDs, site key and hostnames in the config, workflow, verification script and widget. Run the workflow on the intended branch.

## Create the first admin

There is no public registration or default production password. From a trusted terminal in the repo root, start the local Compose app, install the locked dependencies, and authenticate Wrangler with the Cloudflare account containing the database.

```sh
docker compose up -d --wait
npm ci --ignore-scripts
npx --no-install wrangler login
npx --no-install wrangler whoami
bash cloudflare/create-admin.sh --remote
```

Check the account and database before confirming. The [helper](create-admin.sh) prompts for the email and a password twice with hidden password input. Use a password manager. The local Ruby container computes the bcrypt digest. Only the email and digest go to D1. An existing email fails the unique constraint. Sign in at [the CMS](https://jcfrane.cj5g44dwv8.workers.dev/admin/sign-in) after creation.

## Bot protection and budget

* The [edge filter](proxy.mjs) rejects unrelated paths and public writes before waking Rails. When adding a Rails route, update the allowlist and tests. Keep the public cache list narrower than the route list. A response with cookies, private cache directives or a non-200 status is never stored. Public HTML can be cached for five minutes per location and release. Admin requests bypass cache.
* [Managed Turnstile](https://developers.cloudflare.com/turnstile/plans/) is free. The Worker checks the token server-side for the exact hostname and `cms_login` action. A missing secret closes sign-in. The [rate limit bindings](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/) allow roughly 5 sign-in attempts and 120 other accepted requests per IP per minute per location. Rails also limits attempts. Distributed bots and sustained legitimate traffic can still increase usage.
* [Workers Paid](https://developers.cloudflare.com/workers/platform/pricing/) starts at US$5 per account per month. The **US$5–6 target** assumes light traffic and available shared allowances. [Container pricing](https://developers.cloudflare.com/containers/platform/pricing/) includes 25 GiB-hours of RAM, 200 GB-hours of disk and 375 active CPU minutes monthly. At 100 running hours RAM adds about $0.45. At 170 hours RAM and disk add about $0.96. A 30-day continuously running container would bring the base plus RAM and disk to about $9.95, before other usage and tax. Avoid frequent uptime pings that prevent sleep.
* Review Workers, Durable Objects, Containers, [D1](https://developers.cloudflare.com/d1/platform/pricing/) and [R2](https://developers.cloudflare.com/r2/pricing/) usage in the account dashboard. R2 Standard includes 10 GB-month, 1 million Class A and 10 million Class B operations monthly. D1 includes 5 GB, 25 billion rows read and 50 million rows written monthly. Overage is metered. There is no hard spending cap.

## Testing and recovery

```sh
npm ci --ignore-scripts
npm test
npx --no-install wrangler d1 migrations apply DB --local
npx --no-install wrangler deploy --dry-run
docker compose exec web bin/ci
```

Use Node 24 and a running Docker engine. For local container testing use `npx --no-install wrangler dev --local` with a test-only `SECRET_KEY_BASE` and Cloudflare's [Turnstile test keys](https://developers.cloudflare.com/turnstile/troubleshooting/testing/). Keep local values in ignored `.dev.vars`. The admin helper accepts `--local` for the emulator.

To recover from a bad release, restore the last compatible Worker version in Deployments while its image is available, or revert the faulty change on `main` and let CI rebuild. Verify `/up`, the home page and the CMS. Rolling back code leaves D1 and R2 unchanged. Before a destructive data change, export D1 and back up R2 separately. [D1 Time Travel](https://developers.cloudflare.com/d1/reference/time-travel/) covers 30 days on Workers Paid. Pause writes before a restore and check the matching blobs and signed URLs afterwards.

Before moving the domain, review any existing content and uploads, provision the admin, test sign-in and publishing, and save the current DNS targets for rollback. The custom domain and TLS change are separate from the release workflow.
