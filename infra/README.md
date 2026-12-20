# Terraform

Terraform state is stored in a private S3 bucket. Each folder has its own state file.

| Folder | State key | Purpose |
| --- | --- | --- |
| `bootstrap/` | `bootstrap/terraform.tfstate` | The state bucket itself |
| `github-actions/` | `github-actions/terraform.tfstate` | The IAM roles that GitHub Actions uses |
| `envs/dev/` | `dev/terraform.tfstate` | The dev environment |
| `envs/prod/` | `prod/terraform.tfstate` | The prod environment |

The bucket is encrypted and versioned, blocks public access and accepts only HTTPS.
It is the exception to the daily cleanup rule: never destroy it.

## Daily use

Sign in, choose the AWS profile for this terminal, then run Terraform from the repository folder:

```powershell
aws login --profile task-api-login
$env:AWS_PROFILE = "task-api-terraform"
terraform -chdir=infra/envs/dev init
terraform -chdir=infra/envs/dev plan
```

The dev and prod code has no profile name, because GitHub Actions uses a role instead.

## GitHub Actions access

GitHub Actions signs in to AWS with OIDC. No AWS key is stored in GitHub.

| Role | Who can use it | Access |
| --- | --- | --- |
| `budget-platform-plan` | Pull requests and `main` | Read only |
| `budget-platform-apply-dev` | Jobs in the `dev` environment | Changes dev |
| `budget-platform-apply-prod` | Jobs in the `prod` environment | Changes prod |

Apply `github-actions/` only from your computer. CI must not change its own permissions.
The `dev` and `prod` environments in GitHub must require approval and allow only `main`.
Do not delete an environment while its role exists.

## How a change reaches AWS

1. A pull request runs fmt, validate, tflint and checkov. Then it shows the dev and prod plans and the cost.
2. The merge to `main` starts the `Terraform apply` workflow. It plans dev first, then prod.
3. If a plan has changes, the run waits for an approval. Read the plan in the run summary before you approve.
4. The apply stops if the plan is different from the approved plan.

`bootstrap/` and `github-actions/` are not part of this workflow. Apply them from your computer.

## Drift

The `Terraform drift` workflow compares AWS with the code every day and opens an issue for each environment that differs.
To fix drift, run the `Terraform apply` workflow again, or change the code if the new value is correct.
The next drift check closes the issue.

## State lock

Only one run can use a state file at a time. If you see `Error acquiring the state lock`,
read `Who` and `Created` in the message and wait for the other run to finish.
Use `terraform force-unlock` only when you are sure that no other run is active.

## Local copy of the state

The AWS Free plan ends, so AWS must not hold the only copy.
Run this after every apply:

```powershell
aws s3 sync s3://budget-platform-tfstate-9f3c71 "$HOME\terraform-state-backup" --exclude "*.tflock" --profile task-api-login
```

State can contain secrets in plain text. Keep the copy outside Git and do not share it.

## How the bucket was created

The bucket could not store its own state before it existed. It was created with local state first.
Then `backend.tf` was added and `terraform init -migrate-state` moved the state into the bucket.
