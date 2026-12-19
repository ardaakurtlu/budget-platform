# ADR-002: CloudNativePG for PostgreSQL

- Status: Accepted
- Date: 2026-12-19

## Context

The application stores its data in PostgreSQL. This data is the only part of the
platform that cannot be rebuilt from Git. The database must run on the local k3d
clusters from ADR-001, cost nothing, and support a tested restore.

## Options considered

### Option 1: CloudNativePG operator

- Good: The database, its backups and its upgrades are described in YAML.
- Good: It supports continuous backup and recovery to a point in time.
- Good: It is open source and runs both locally and in AWS.
- Bad: It adds an operator and new resource types that we must learn.
- Bad: Each minor version is supported for only about six months.
- Bad: The project officially supports only standard Kubernetes, not k3s.

### Option 2: A plain StatefulSet

- Good: It uses only basic Kubernetes objects and is easy to understand.
- Bad: We would have to write and test backup, restore and failover ourselves.
- Bad: Major PostgreSQL upgrades would be manual work.

### Option 3: Amazon RDS

- Good: AWS manages the server, the backups and the minor upgrades.
- Bad: It uses the AWS credit all the time, which goes against ADR-001.
- Bad: Local clusters would depend on a remote database.
- Bad: We would learn less about operating a database.

## Comparison

| Topic | CloudNativePG | StatefulSet | Amazon RDS |
| --- | --- | --- | --- |
| Backup | Scheduled, with WAL archive | Own scripts | Managed |
| Restore | Into a new cluster | Own scripts | Into a new instance |
| Upgrades | Declared in YAML | Manual | Mostly managed |
| Cost | Free | Free | Uses AWS credit |

## Decision

We choose CloudNativePG. The main reason is restore: it gives us point-in-time
recovery without writing our own scripts, and it costs nothing.

- Start with version 1.31, which supports Kubernetes 1.35 to 1.37.
- Use the Barman Cloud plugin for backups. The built-in Barman Cloud support is
  deprecated and will be removed in version 1.32.
- Store backups in S3-compatible storage outside the cluster.

## Consequences

- A restore creates a new database cluster. The application must then be pointed
  to it, so the restore runbook must include this step.
- We must upgrade the operator regularly. Version 1.31 is supported until about
  June 2027.
- The plugin needs TLS certificates. We plan to use cert-manager for them.
- Main risk: we are responsible for the data. A backup that was never restored
  may not work. We will run a restore drill and measure RPO and RTO.
- The local backup storage is on the same computer as the clusters, so it does
  not protect against a disk failure. The project must use only test data until
  a copy exists somewhere else.

## Review this decision when

- A restore drill fails and we cannot fix the cause.
- The operator does not work reliably on k3d.
- The application starts to store real user data.

## Sources

- [CloudNativePG: Supported releases](https://cloudnative-pg.io/docs/current/supported_releases/)
- [CloudNativePG: Recovery](https://cloudnative-pg.io/docs/current/recovery/)
- [Barman Cloud plugin: Migration](https://cloudnative-pg.io/plugin-barman-cloud/docs/migration/)
