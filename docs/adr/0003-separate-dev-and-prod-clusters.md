# ADR-003: Separate k3d clusters for dev and prod

- Status: Accepted
- Date: 2026-12-21

## Context

ADR-001 runs the platform on local k3d clusters. We must decide how to keep
`dev` and `prod` apart: in two clusters, or in one cluster with two namespaces.
This choice affects every deployment, the GitOps layout and memory use.
Both environments must run at the same time on one computer with 16 GB of RAM.
Docker can use about 7.6 GiB of it.

## Options considered

### Option 1: Two k3d clusters

- Good: A Kubernetes upgrade or a broken cluster-wide tool can be tested in
  `dev` first, without touching `prod`.
- Good: Cluster-wide objects, such as CRDs and operators, are separate.
- Good: A wrong `kubectl` command can only reach the cluster in the current context.
- Bad: The control plane and platform tools run twice, so it uses more memory.
- Bad: There are two sets of ports and two kubeconfig contexts to manage.

### Option 2: One cluster with a namespace for each environment

- Good: It uses less memory and has only one cluster to maintain.
- Bad: CRDs, operators and the Kubernetes version are shared. A bad upgrade
  breaks `dev` and `prod` together.
- Bad: Separation depends on RBAC, NetworkPolicy and quotas being correct.
- Bad: The two environments compete for the same nodes.

## Measurement

Both clusters were idle, with only the k3s system pods. Memory was measured
with `docker stats` on 2026-12-21.

| Cluster | Memory |
| --- | --- |
| `budget-dev` | about 993 MiB |
| `budget-prod` | about 874 MiB |
| Total | about 1.87 GB |

The second cluster adds about 0.9 GB. This is the saving that option 2 would give.

## Decision

We choose option 1. `dev` and `prod` run in separate k3d clusters,
`budget-dev` and `budget-prod`, both created from files in `infra/k3d/`.
The main reason is upgrade safety: from Phase 3 we install cluster-wide tools
such as Argo CD and CloudNativePG, and we want to upgrade them in `dev` first.

- Each cluster has its own ports and its own local registry.
- Creating the `prod` cluster does not switch the current `kubectl` context.

## Consequences

- Every platform tool is installed twice, once in each cluster.
- Commands for `prod` must name the context: `--context k3d-budget-prod`.
- Images are not shared between the local registries. From Phase 3, both
  clusters pull from GHCR, so promotion moves a tag, not an image.
- Main risk: memory. Only about 1.5 GB of RAM stayed free in Windows with both
  clusters running. We stop the clusters when we do not use them, and we
  measure again before Phase 5 adds monitoring.

## Review this decision when

- Both clusters cannot run at the same time with the Phase 5 monitoring stack.
- The project moves to AWS in Phase 9, where a cluster costs credit.

## Sources

- [k3d: Using config files](https://k3d.io/v5.0.3/usage/configfile/)
- [Kubernetes: Namespaces](https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/)
