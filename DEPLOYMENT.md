# Deployment

This document describes how the `saas` service is containerized, how the pieces
talk to each other, and how images are built, published, and deployed.

## Architecture

The stack is three containers on a single private Docker network (`backend`):

```
            host :${API_PORT:-3000}
                    │
                    ▼
        ┌───────────────────────┐
        │        api            │   NestJS (Node 20), listens on :3000
        │  ghcr.io/imranfarooq- │   GET /health -> { "status": "ok" }
        │        dev/saas       │
        └──────────┬────────────┘
                   │  (network: backend, internal only)
        ┌──────────┴───────────┐
        ▼                      ▼
┌────────────────┐    ┌────────────────┐
│   postgres     │    │     redis      │
│  postgres:15   │    │    redis:7     │
│  :5432         │    │    :6379       │
└────────────────┘    └────────────────┘
```

- **api** — the only service published to the host (`${API_PORT:-3000} -> 3000`).
- **postgres** and **redis** have **no published ports**. They are reachable only
  from inside the `backend` network, addressed by their service names.

## Network and internal communication

- All services join the user-defined bridge network `backend`.
- The api reaches its dependencies by **service name**, not by host port:
  - `DATABASE_URL=postgresql://<user>:<pass>@postgres:5432/<db>`
  - `REDIS_URL=redis://redis:6379` with `REDIS_HOST=redis`, `REDIS_PORT=6379`
    (the application reads `REDIS_HOST`/`REDIS_PORT`).
- `depends_on` uses `condition: service_healthy`, so the api starts only after
  Postgres and Redis report healthy.
- Health:
  - api — `GET /health` (also the container `HEALTHCHECK`).
  - postgres — `pg_isready`.
  - redis — `redis-cli ping`.

## Image

- Registry image: `ghcr.io/imranfarooq-dev/saas` (tags `latest` and the commit SHA).
- Multi-stage `Dockerfile` (`node:20-slim`):
  - **build stage** — `npm install`, `npx prisma generate`, `nest build`.
  - **runtime stage** — production deps only, the generated Prisma client copied
    from the build stage, runs as the non-root `node` user, `EXPOSE 3000`, and a
    `HEALTHCHECK` against `/health`. Entry point: `node dist/src/main.js`.

## CI/CD workflows

| Workflow | Trigger | What it does |
| --- | --- | --- |
| `ci.yml` (pre-existing, untouched) | push/PR to `main`, dispatch | install, prisma generate, test |
| `docker-publish.yml` | `workflow_dispatch`, tags `v*` | build and push the image to GHCR (`:latest`, `:<sha>`), GHA cache |
| `deploy.yml` | push to `main`, `workflow_dispatch` | on a self-hosted runner: login to GHCR, `docker compose pull`, `docker compose up -d`, prune |

`docker-publish.yml` is intentionally **manual/tag-triggered** (not on every push
to `main`). Publish the image at least once before the first deploy so that
`:latest` exists in GHCR:

```bash
# from the GitHub UI: Actions -> docker-publish -> Run workflow
# or push a release tag:
git tag v0.1.0 && git push origin v0.1.0
```

## Required secrets and access

- **No manually-created repository secrets are required.** Both workflows
  authenticate to GHCR with the automatic `GITHUB_TOKEN`
  (`packages: write` for publish, `packages: read` for deploy).
- `deploy.yml` requires a **self-hosted runner** on the target Mac with Docker
  Desktop running. See `RUNNER-SETUP.md`.
- Ensure the GHCR package `saas` is accessible to the repository (link the package
  to this repo, or keep it private within the `imranfarooq-dev` account — the
  `GITHUB_TOKEN` can read it).

## Commands

Local development with the full stack:

```bash
cp .env.example .env
make up          # docker compose up -d --build
make health      # curl http://127.0.0.1:3000/health
make logs        # follow api logs
make down        # stop
make clean       # stop and drop volumes
```

App-only tasks (no Docker):

```bash
make install
make build       # prisma generate + nest build
make test
```

Manual deploy on the target Mac (what `deploy.yml` automates):

```bash
make deploy      # docker compose pull && up -d && image prune
```

## Database migrations

The runtime image does not run migrations automatically. Apply the schema once
Postgres is up, from a checkout with dev dependencies installed:

```bash
DATABASE_URL="postgresql://saas:change-me@localhost:5432/saas" npx prisma migrate deploy
```

(Expose Postgres temporarily or run the command from inside the `backend` network
if the database is not published to the host.)
