# JC Frane's website

My blog, projects and single-user CMS run on Ruby on Rails. Local development uses PostgreSQL.

See the [Cloudflare deployment guide](cloudflare/README.md) for the production container, D1, R2, bot protection, GitHub Actions, costs and recovery. The Laravel Cloud instructions below cover the separate PostgreSQL setup.

## Run it locally

You need [Docker](https://docs.docker.com/get-started/get-docker/).

```sh
docker compose up
```

Then open <http://localhost:3200>. The first run takes a few minutes, because it installs Ruby, the gems and the database. It also adds sample posts and projects, which are never added to the live site.

The CMS is at <http://localhost:3200/admin>. The sample user for your own machine is `me@example.com`, with the password `password`.

| To do this | Run |
| --- | --- |
| Run the tests | `docker compose exec web bin/rails test` |
| Run every check that GitHub runs | `docker compose exec web bin/ci` |
| Add the sample content again | `docker compose exec web bin/rails db:seed` |
| Open a Rails console | `docker compose exec web bin/rails console` |
| Apply a change to the Gemfile | `docker compose exec web bundle install`, then `docker compose restart web` |
| Stop everything | `docker compose down` |
| Stop, and erase the database and gems | `docker compose down --volumes` |

The frames of the share images are in `lib/share_image`. The app writes each title on them in Tinos Bold, which is included there with its license.

The editor for posts is built on [CodeMirror](https://codemirror.net), kept as one file in `vendor/javascript`. To update it, run `npm install && npm run build` in `lib/codemirror`.

## Deploy to Laravel Cloud

1. Create an application from this repository. Cloud detects Rails and fills in the build and start commands.
2. Add a Postgres 18 database in the same region. Cloud sets `DATABASE_URL`, and runs `bin/rails db:prepare` on each deploy.
3. Attach a private storage bucket as the default bucket. Without one, uploads are lost on the next deploy.
4. After the first deploy, run `bin/rails cms:user EMAIL=you@example.com` as a command in Cloud. It prints the password for signing in at `/admin`. Run it again whenever you need a new password.

Cloud creates `SECRET_KEY_BASE` itself. The app has no encrypted credentials file, so `RAILS_MASTER_KEY` isn't needed.
