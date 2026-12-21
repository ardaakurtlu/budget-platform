# budget-platform

Infrastructure, delivery and operations for [personal-budget-tracker](https://github.com/ardaakurtlu/personal-budget-tracker).

## Structure

| Folder | Contents |
| --- | --- |
| `infra/` | Terraform modules and environments |
| `clusters/` | GitOps configuration per cluster |
| `apps/` | Helm values for each application |
| `docs/adr/` | Architecture decision records |
| `docs/runbooks/` | Guides for handling alerts and failures |
| `docs/postmortems/` | Incident reports |

## Setup

You need Git, Python 3, Docker and [mise](https://mise.en.dev). Run these commands in the repository folder:

```powershell
mise trust
mise install
python -m pip install pre-commit==4.7.0
pre-commit install
```

- `mise.toml` pins the versions of k3d, kubectl, helm, terraform, tflint and gitleaks.

- `.pre-commit-config.yaml` defines the checks that run before every commit.
- Add `%LOCALAPPDATA%\mise\shims` to the start of your PATH to use the pinned tools directly.

## Clusters

You also need GNU Make. On Windows: `winget install --id ezwinports.make -e`

`dev` and `prod` are separate k3d clusters. See [ADR-003](docs/adr/0003-separate-dev-and-prod-clusters.md).

```powershell
make cluster-dev
make cluster-prod
make cluster-dev-delete
make cluster-prod-delete
```

| Purpose | dev | prod |
| --- | --- | --- |
| HTTP traffic | `http://localhost:8080` | `http://localhost:9080` |
| HTTPS traffic | `https://localhost:8443` | `https://localhost:9443` |
| Push images | `localhost:5600` | `localhost:5601` |
| Image address inside the cluster | `budget-dev-registry:5600` | `budget-prod-registry:5601` |
| kubectl context | `k3d-budget-dev` | `k3d-budget-prod` |

Creating `prod` does not switch your kubectl context. Use `--context k3d-budget-prod` for prod.
Deleting a cluster also deletes the images in its registry.
To free memory without deleting, run `k3d cluster stop budget-prod`.

## Workflow

`main` is protected. Every change goes through a branch and a pull request.
