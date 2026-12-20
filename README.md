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

## Dev cluster

You also need GNU Make. On Windows: `winget install --id ezwinports.make -e`

```powershell
make cluster-dev
make cluster-dev-delete
```

| Address | Purpose |
| --- | --- |
| `http://localhost:8080` | HTTP traffic to the cluster |
| `https://localhost:8443` | HTTPS traffic to the cluster |
| `localhost:5600` | Push images to the local registry |
| `budget-dev-registry:5600` | Image address inside the cluster |

Deleting the cluster also deletes the images in its registry.

## Workflow

`main` is protected. Every change goes through a branch and a pull request.
