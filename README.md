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

## Workflow

`main` is protected. Every change goes through a branch and a pull request.
