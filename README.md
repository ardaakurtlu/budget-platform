# budget-platform

Infrastructure, delivery and operations for [personal-budget-tracker](https://github.com/ardaakurtlu/personal-budget-tracker).

## Architecture

A change goes from a merge in the application repository to dev, and then to
prod. Both steps are pull requests in this repository.

```mermaid
flowchart TB
    subgraph app["personal-budget-tracker repository"]
        ci["CI<br/>test, scan, build"]
    end

    ghcr[("GHCR<br/>container images")]

    subgraph platform["budget-platform repository"]
        devValues["Dev version<br/>values-dev.yaml"]
        prodValues["Prod version<br/>values-prod.yaml"]
        actions["GitHub Actions<br/>Terraform plan, apply, drift"]
    end

    subgraph local["Local computer"]
        dev["dev k3d cluster<br/>Argo CD"]
        prod["prod k3d cluster<br/>Argo CD"]
    end

    subgraph aws["AWS Free plan"]
        iam["IAM roles<br/>short-lived access"]
        state[("S3<br/>Terraform state")]
    end

    ci -->|"push images"| ghcr
    ci -->|"automatic pull request"| devValues
    devValues -->|"make promote<br/>pull request"| prodValues
    devValues -->|"Argo CD syncs"| dev
    prodValues -->|"Argo CD syncs"| prod
    ghcr -.-> dev
    ghcr -.->|"pull images"| prod
    actions -->|"OIDC, no stored keys"| iam
    iam --> state
```

Dev and prod are separate clusters with the same parts inside:

```mermaid
flowchart LR
    browser(["Browser"])
    git[("budget-platform<br/>Git repository")]

    subgraph cluster["One k3d cluster (dev or prod)"]
        traefik["Traefik<br/>Ingress"]
        cert["cert-manager<br/>local CA"]
        argocd["Argo CD<br/>decrypts SOPS secrets"]

        subgraph budget["budget namespace"]
            frontend["Frontend<br/>React, nginx"]
            api["API<br/>FastAPI"]
            db[("PostgreSQL 16")]
        end

        cnpg["CloudNativePG<br/>operator"]
    end

    browser -->|"HTTPS"| traefik
    traefik -->|"/"| frontend
    traefik -->|"/api"| api
    api --> db
    cert -.->|"certificate"| traefik
    cnpg -.->|"manages"| db
    git -->|"pull changes"| argocd
    argocd -.->|"deploys"| budget
    argocd -.->|"installs"| cnpg
```

## Structure

| Folder | Contents |
| --- | --- |
| `infra/` | Terraform modules and environments |
| `clusters/` | GitOps configuration per cluster |
| `apps/` | Helm chart and values for each application |
| `docs/adr/` | Architecture decision records |
| `docs/runbooks/` | Guides for handling alerts and failures |
| `docs/postmortems/` | Incident reports |
| `scripts/` | Helper scripts used by the Makefile |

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
Deleting a cluster also deletes its database and the images in its registry.
To free memory without deleting, run `k3d cluster stop budget-prod`.

## GitOps

Each cluster runs its own Argo CD. The `root` application watches
`clusters/<env>/apps` on `main` and creates every application in that folder.

Set up a new cluster in this order (replace `dev` with `prod` for prod):

1. `make cluster-dev`
2. `make cert-manager-dev`, then load the CA: [local-ca.md](docs/runbooks/local-ca.md)
3. Set up read-only access: [cluster-access.md](docs/runbooks/cluster-access.md)
4. Load the age key of the cluster: [sops-age.md](docs/runbooks/sops-age.md)
5. `make argocd-dev`
6. `make gitops-dev`

To change an application, merge a pull request. Argo CD applies it in a few
minutes and reverts manual changes. To add an application, add a file to
`clusters/<env>/apps`.

Open the web UI at `https://localhost:8090` with the user `admin`:

```powershell
kubectl --context k3d-budget-dev -n argocd port-forward svc/argocd-server 8090:443
```

The first password is in the secret `argocd/argocd-initial-admin-secret`.

## Database

CloudNativePG runs one PostgreSQL 16 instance in each cluster. The files are in
`clusters/<env>/database`.

| Item | Value |
| --- | --- |
| Namespace | `budget` |
| Address inside the cluster | `budget-db-rw:5432` |
| Database and user | `budget` |
| Credentials | secret `budget-db-credentials`, encrypted with SOPS |

```powershell
kubectl --context budget-dev-viewer -n budget get cluster,pods,pvc
```

There is no backup yet, so use only test data. Argo CD never deletes the
database, even when its file is removed from Git.

## Application

The Helm chart `apps/budget-tracker` runs the API, the frontend and the Ingress.
Dev and prod use the same chart. Only the values files are different.

| Item | dev | prod |
| --- | --- | --- |
| Address | `https://dev.budget.localhost:8443` | `https://prod.budget.localhost:9443` |
| Settings | `values-dev.yaml` | `values-prod.yaml` |

- The browser calls the API under `/api`. Only `/api/transactions` and
  `/api/summary` are open. `/metrics` is reachable only inside the cluster.
- The image tag is a full commit SHA of the application repository.

See what a change does before you commit it:

```powershell
helm template apps/budget-tracker --values apps/budget-tracker/values-dev.yaml
```
## Image updates

A merge in personal-budget-tracker changes dev in these steps:

1. The application CI tests, scans and publishes the images.
2. Its `update-dev` job opens a pull request here from the branch
   `deploy/dev-image`. A newer version updates the same pull request.
3. After the merge, Argo CD deploys the new version to dev.

The chart accepts only full commit SHAs as image tags, so `latest` fails the
`checks` job.

The job uses the GitHub App `ardaakurtlu-budget-deploy`, installed only on this
repository. Its key is a secret in the `platform-update` environment of
personal-budget-tracker, and only the `main` branch can read it. To replace the
key, create a new one in the app settings, update the secret
`PLATFORM_APP_PRIVATE_KEY`, then delete the old key.

## Promotion to prod

`make promote` checks that dev is healthy, then opens a pull request that
copies the dev image tag to prod. Merging it is the approval. The `checks` job
rejects a prod version that was never in dev.

See [promotion.md](docs/runbooks/promotion.md) for the steps and
[rollback.md](docs/runbooks/rollback.md) for the way back.

## Workflow

`main` is protected. Every change goes through a branch and a pull request.
