# ADR-004: Run database migrations in an Argo CD PreSync Job

- Status: Accepted
- Date: 2026-12-25

## Context

The API creates its tables at startup with `create_all`. This creates missing
tables, but it cannot change an existing one. We will use Alembic, which keeps
every schema change in a numbered file. We must decide where the migrations
run, what a rollback does, and how existing databases start to use Alembic.

- Dev and prod already have a `transactions` table with data.
- During a deploy, the old and the new version use the same database.
- A rollback is a Git revert. It changes the image, not the database.
- There is no automatic database backup yet.

## Options considered

### Option 1: Argo CD PreSync Job

- Good: It runs once for each sync, before the new pods start.
- Good: If it fails, the sync stops and the old version keeps running.
- Good: The migration has its own logs and its own time limits.
- Bad: It depends on Argo CD. Docker Compose needs its own migration step.
- Bad: It runs on every sync, so it must be safe to run many times.

### Option 2: Init container in the API pod

- Good: It is plain Kubernetes and does not need Argo CD.
- Good: If it fails, the new pod does not become ready.
- Bad: It runs for every new pod, also when a pod only restarts on another node.
- Bad: With more than one replica, two migrations can run at the same time.

### Option 3: Migrations at API startup

- Good: It needs no new Kubernetes object.
- Bad: It has the same problem with more than one replica.
- Bad: A slow migration delays the startup, and the liveness probe can restart
  the container in the middle of it.

## Decision

We choose option 1. The main reason is that a failed migration stops the deploy
before any pod changes.

**How it runs**

- The Job uses the same image as the API and brings the database to the newest
  revision in that image.
- The Job has a lock timeout, so it cannot block the API for long. It does not
  use the 3 second statement timeout of the API.

**An older image meets a newer schema**

- Alembic fails when the database has a revision that the image does not know.
  The Job checks this first. If the revision is unknown, it changes nothing,
  writes a message to the log and succeeds.
- This is safe only because every migration must work with the previous release.
  We add first and remove later (expand and contract).
- We never run `alembic downgrade` automatically, because it can delete data.

**Existing databases**

- The first migration creates the `transactions` table only if it is missing.
  Dev and prod then use the same steps as an empty database, and nobody has to
  run `alembic stamp` by hand.
- `create_all` stays in the API until the Job works in dev and prod.

## How a rollback works after a migration

1. Revert the promotion pull request, as in the rollback runbook.
2. The Job of the older image finds an unknown revision and succeeds.
3. The older version starts and uses the newer schema.

This works back to the release before the change. After a migration removes a
column, releases that still use this column are not safe to roll back to.

## Consequences

- Schema changes are reviewed in Git and applied in order.
- A column rename needs several releases, and each one must reach prod before
  the next.
- The first migration checks only that the table exists, not that its columns
  are correct. We compare the real tables with the models before we use it.
- Main risk: a migration that breaks the old version while it still runs. We
  reduce it with small steps, a test in dev and a lock timeout.
- Argo CD repeats a failed sync up to 10 times with our settings. In issue 74
  we test how fast a fix can replace a failed migration.

## Test

Tested on 2026-12-25 with Alembic 1.20.1 and a local SQLite database. The
tests on PostgreSQL follow in issue 73.

| Case | Result |
| --- | --- |
| Empty database | All migrations ran |
| Table with data, no Alembic | First migration skipped the table, data was kept |
| Run again | No change, success |
| Older image, newer schema | Failed: `Can't locate revision` |

The last result is why the Job needs its own check.

## Review this decision when

- We stop using Argo CD.
- A migration takes so long that it delays every deploy.

## Sources

- [Argo CD: Sync phases and waves](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-waves/)
- [Argo CD: Automated sync](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/)
- [Alembic: Commands](https://alembic.sqlalchemy.org/en/latest/api/commands.html)
- [Kubernetes: Init containers](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/)
