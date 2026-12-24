# Self-hosted runner setup (macOS)

`deploy.yml` runs on a **self-hosted runner** on your Mac rather than over SSH.
The deploy job pulls the published image from GHCR and (re)starts the Compose
stack locally. Until you register a runner, deploy jobs simply **queue and wait**
(or are cancelled by a newer run) — they never fail the workflow.

## Prerequisites

- **Docker Desktop installed and running.** The deploy steps call
  `docker login`, `docker compose pull`, `docker compose up -d`, and
  `docker image prune`.
- The repository checked out is not required beforehand; the workflow checks it
  out into the runner's work folder on each run.

## Register the runner

1. In GitHub, open the repository:
   `https://github.com/imranfarooq-dev/saas`
2. Go to **Settings → Actions → Runners → New self-hosted runner**.
3. Choose **macOS** and your architecture (Apple Silicon = `arm64`).
4. Follow the shown download commands, then configure with the token GitHub
   generates for you (it is short-lived and yours to create):

   ```bash
   ./config.sh \
     --url https://github.com/imranfarooq-dev/saas \
     --token <THE_TOKEN_GITHUB_SHOWS_YOU> \
     --labels self-hosted
   ```

5. Start the runner, either interactively:

   ```bash
   ./run.sh
   ```

   or as a background service that survives reboots:

   ```bash
   ./svc.sh install
   ./svc.sh start
   ```

The workflow targets `runs-on: [self-hosted]`, which matches the default
`self-hosted` label, so no extra labels are needed.

## First deploy ordering

`docker-publish.yml` is manual/tag-triggered, so publish the image **once**
before the first deploy (Actions → docker-publish → Run workflow, or push a `v*`
tag). The deploy step uses `docker compose pull --ignore-pull-failures`, so if
`:latest` is not in GHCR yet, Compose falls back to building the api image
locally from the `Dockerfile` instead of failing.

## Environment on the runner

`docker compose` reads an optional `.env` from the working directory. The
workflow checks the repo out fresh each run, so either:

- rely on the built-in defaults in `docker-compose.yml` (every variable has a
  `${VAR:-default}` fallback), or
- place a persistent `.env` in the runner's checkout directory with production
  values (`JWT_SECRET`, `POSTGRES_PASSWORD`, etc.). Copy `.env.example` as a
  starting point.

## Verify

```bash
curl http://127.0.0.1:3000/health
# {"status":"ok"}
```
