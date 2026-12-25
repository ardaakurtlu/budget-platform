# Learning log

## 2026-12-19 - Session 1: Repository skeleton

### What I did

- Created the platform repository, separate from the application
- Added ignore rules, issue forms and a pull request template
- Protected the main branch

### What I learned

- Direct pushes to `main` are blocked, so every change is reviewed and recorded in a pull request.
- `dev` and `prod` have separate folders and separate Terraform state, so a mistake in one does not affect the other.
- Deleting a leaked password in a new commit is not enough, because it stays in the Git history. The password must be revoked first.

## 2026-12-19 - Session 2: Work tracking

### What I did

- Replaced the default labels with seven labels that describe the type of work
- Created milestones for Phases 0 to 2, each with a gate and a due date
- Built a project board and opened the first 12 issues

### What I learned

- Labels show the type of work, milestones show the goal, and the board shows the status.
- A good issue explains why the work matters and how to verify that it is done.
- The AWS Free plan does not charge for usage, but some actions, such as joining AWS Organizations, upgrade the account to the Paid plan.

## 2026-12-19 - Session 3: Toolchain and CI

### What I did

- Pinned the tool versions in `mise.toml`
- Added pre-commit hooks for secrets, YAML, Terraform formatting and basic file checks
- Added a CI workflow and made its check required for merging into `main`
- Tested both layers with a fake secret and a deliberately broken commit

### What I learned

- Local hooks give fast feedback, but `--no-verify` skips them. Only a required CI check protects `main`.
- The gitleaks hook scans only staged changes, so CI scans the full Git history in a separate step.
- Actions are pinned to a commit, because a tag can be moved to different code.
- A squash merge creates a new commit, so the old branch can be deleted without losing work.

## 2026-12-19 - Session 4: First decision records

### What I did

- Added a template for architecture decision records
- Wrote ADR-001: local k3d clusters and the AWS Free plan only
- Wrote ADR-002: CloudNativePG for PostgreSQL
- Merged both through pull requests after CI passed, which completes the Phase 0 gate

### What I learned

- An ADR explains why a decision was made, including the downsides of the chosen option.
- Separate clusters on one computer protect against software mistakes, but not against a disk failure.
- A StatefulSet gives a pod a stable name and disk, but it does not know how to back up or restore PostgreSQL. An operator does.
- A backup is proven only after a successful restore.
- Reading `git status` before a commit catches files in the wrong folder.

## 2026-12-19 - Session 5: Application readiness audit

### What I did

- Audited personal-budget-tracker for health endpoints, shutdown, logs, metrics and container users
- Tested the application with Docker Compose, including a stopped database
- Opened five issues in the application repository for the gaps

### What I learned

- Liveness asks if the process is alive. Readiness asks if it can serve traffic. A database failure should only affect readiness.
- Exit code 0 after SIGTERM means a clean shutdown. Exit code 137 means the process was killed.
- A container runs as root unless the image or the runtime sets another user.
- Only one container can use a host port. A container in the `Created` state with no logs never started.

## 2026-12-20 - Session 6: AWS account security

### What I did

- Turned on MFA for the sign-in that owns the AWS account
- Created a $5 monthly budget with email alerts at $1 and $5
- Created a read-only role and proved that it cannot create a user
- Corrected ADR-001, because AWS created an organization at sign-up

### What I learned

- My account has no root password. My AWS sign-in owns it, so that sign-in needs MFA.
- A role gives temporary credentials. An IAM user can have permanent keys that may leak.
- A trust policy says who can use a role. A permission policy says what the role can do.
- A budget must ignore credits. Otherwise the cost looks like zero and no alert is sent.
- `AccessDenied` can be the expected result of a security test.

## 2026-12-20 - Session 7: Dev cluster from code

### What I did

- Added a k3d config file for the dev cluster with a local registry
- Added Makefile targets to create and delete the cluster
- Pushed a test image to the registry and opened it through Traefik
- Deleted the cluster and created it again with one command

### What I learned

- A config file makes a cluster repeatable. Objects that I create by hand are lost with the cluster.
- `localhost` inside a node is the node itself, so the cluster uses the registry's container name.
- A 404 from Traefik means that it works but has no route for that address.
- Makefile commands must start with a tab, not spaces.
- Binding ports to 127.0.0.1 keeps the cluster hidden from other devices.

## 2026-12-20 - Session 8: Terraform remote state

### What I did

- Created a private, versioned and encrypted S3 bucket with Terraform
- Moved the bootstrap state from my computer into the bucket
- Gave dev and prod separate state files
- Proved that a second run is blocked while the state is locked
- Saved a local copy of the state outside Git

### What I learned

- State is Terraform's record of what exists. Without it, Terraform does not know what it manages.
- State can contain secrets in plain text, so it must never be in Git.
- The bucket cannot store its own state before it exists, so the first apply uses local state.
- Separate state limits the damage of a mistake to one environment.
- The lock is a small file in S3. A second run cannot create it while it exists.

## 2026-12-20 - Session 9: Terraform in CI

### What I did

- Let GitHub Actions sign in to AWS with OIDC, without stored keys
- Added a read-only role for plans and separate apply roles for dev and prod
- Added lint, plan and cost results to pull requests
- Applied a change from CI after my approval
- Changed a value in AWS by hand. The drift check opened an issue and closed it after the fix

### What I learned

- OIDC gives a job a short-lived identity. There is no key that can leak.
- The trust policy checks the exact repository and the branch, pull request or environment.
- A GitHub environment must be protected before a role trusts it. Otherwise the approval can be skipped.
- The approved plan and the applied plan can differ, so the workflow compares their checksums.
- Drift means that AWS and the code are different. The fix is to apply the code again or change the code.

## 2026-12-21 - Session 10: Separate dev and prod

### What I did

- Added a k3d config file and Makefile targets for the prod cluster
- Ran dev and prod at the same time and measured their memory
- Wrote ADR-003 to keep dev and prod in separate clusters

### What I learned

- A namespace separates names, not the cluster. CRDs, operators and the Kubernetes version are shared.
- Separate clusters let me test an upgrade in dev before prod, but every tool runs twice.
- An idle k3d cluster uses about 0.9 to 1 GB of memory.
- Two clusters on one computer need different host ports.
- A tool that switches the kubectl context by itself can send my next command to the wrong cluster.

## 2026-12-21 - Session 11: Trusted HTTPS

### What I did

- Installed cert-manager v1.21.4 with Helm from a values file and a Makefile target
- Created a root CA and one intermediate CA per cluster with openssl, outside Git
- Limited every CA to budget.localhost with name constraints
- Trusted the root certificate in Windows and served a test page on dev and prod
- Let cert-manager create the certificates from the Ingress annotation

### What I learned

- An ingress controller routes requests by host name. Traefik ends TLS and sends plain HTTP to the pod.
- The browser trusts a site when it can follow the chain from the site certificate to a trusted root.
- Keeping the root key offline and giving each cluster its own intermediate limits the damage of a leak.
- A name constraint stops a leaked CA key from signing certificates for other sites.
- A secret with a private key is created by hand until we encrypt secrets in Git.


## 2026-12-21 - Session 12: Admin and read-only cluster access

### What I did

- Bound the group budget-viewers to the built-in ClusterRole view in both clusters
- Created a client certificate for arda-viewer with openssl and the Kubernetes CSR API
- Added viewer contexts for dev and prod next to the admin contexts
- Stopped k3d from switching the current context and made the viewer context the default
- Checked that the viewer can list pods but cannot delete pods or read secrets

### What I learned

- Kubernetes has no user objects. The API server reads the user from the certificate: CN is the name, O is the group.
- RBAC answers who can do which verb on which resource. A binding connects a role to a user or a group.
- The built-in view role reads most objects but not secrets, because secrets can hold keys.
- A client certificate cannot be revoked, so it should be short-lived. Deleting the binding cuts access at once.
- A server-side dry run still checks permissions, so it is a safe way to test a delete.

## 2026-12-22 - Session 13: Application ready for Kubernetes

### What I did

- Added /healthz and /readyz to the API and tested them with the database stopped
- Changed the API logs to one JSON object per line and hid SQL parameters in errors
- Ran the API and frontend containers as non-root users
- Moved the API URL and CORS origins from the images to environment variables
- Created the Phase 3 milestone and issues #37-#43

### What I learned

- Liveness asks if the process is alive. Readiness asks if it can serve traffic. A database check belongs only in readiness, or a database outage restarts healthy pods.
- A stack trace must stay inside one JSON line, or the log system splits it into many entries.
- A process without root cannot always use ports below 1024, so nginx listens on 8080.
- A new base image can bring old packages. The Trivy gate stopped the pull request until I upgraded them.
- A value built into a frontend image needs a rebuild for every environment. A config file served at runtime does not.

## 2026-12-23 - Session 14: Argo CD and app-of-apps

### What I did

- Installed Argo CD v3.6.7 on dev and prod with Helm, a values file and Makefile targets
- Created a root Application in each cluster that creates the other Applications
- Moved the hello test page under Argo CD
- Scaled the test page to 3 replicas by hand and watched Argo CD return it to 1
- Merged a change to the dev test page and saw it in dev 101 seconds later without kubectl

### What I learned

- In GitOps the cluster pulls its state from Git. Nobody pushes changes with kubectl.
- Synced means the cluster is equal to Git. Healthy means the application works.
- Self-heal reverts manual changes. Prune deletes objects that were removed from Git.
- Argo CD checks Git every 2 to 3 minutes, so a merged change does not appear at once.
- Dev and prod watch different folders, so a change in dev does not reach prod by itself.
- In a Makefile, the target name starts at the beginning of the line and its commands start with a tab.

## 2026-12-23 - Session 15: Encrypted secrets in Git

### What I did

- Created separate age keys for dev and prod, outside Git
- Encrypted a demo secret for each cluster with SOPS
- Added the KSOPS plugin to Argo CD and gave each cluster its own key
- Checked that Argo CD decrypts the secret in dev and prod
- Checked that the dev key cannot decrypt the prod secret
- Replaced the first key pair because the private keys were pasted into a config file and shown in a chat
- Wrote a runbook for key backup and rotation

### What I learned

- Base64 is not encryption. Anyone can decode a Kubernetes secret.
- A public key encrypts and can be shared. Only the private key decrypts.
- SOPS encrypts only the values, so a pull request still shows which secret changed.
- The first key must be loaded into the cluster by hand, because the key that opens Git cannot be in Git.
- A leaked key must be replaced. If it was used, the encrypted passwords must change too, because the Git history stays public.
- When a new object is missing, check the Argo CD application first. Argo CD reads Git only every 2 to 3 minutes.

## 2026-12-24 - Session 16: PostgreSQL with CloudNativePG

### What I did

- Installed the CloudNativePG operator 1.31.0 on dev and prod through Argo CD
- Created a PostgreSQL 16 cluster with one instance in each environment
- Generated a random database password for each environment and encrypted it with SOPS
- Deleted the database pod on dev and prod and checked that the data was still there
- Fixed a missing database on dev: the Application file was in the wrong folder

### What I learned

- An operator adds new object types to Kubernetes. I describe the database in YAML, and the operator creates the pod, the disk and the services.
- The data lives in a PersistentVolumeClaim, not in the pod. A new pod uses the same disk.
- The root application reads only the apps folder. Synced does not mean that everything I wrote is deployed, only that the watched folder is applied.
- Applications start at the same time, so the database waits for the operator with retries.
- Prune=false and Delete=false stop Argo CD from deleting the database when its file is removed from Git.
- A persistent disk is not a backup. Deleting the k3d cluster still deletes the data.

## 2026-12-24 - Session 17: The app as a Helm chart

### What I did

- Wrote one Helm chart for the API, the frontend and the Ingress
- Added a values file for dev and one for prod
- Added checks that render the chart for both environments before every commit
- Deployed the app to dev and prod with Argo CD
- Added transactions in the browser on both, without a certificate warning
- Removed the hello test page from both clusters

### What I learned

- A chart is a template. The values files hold only what is different between dev and prod.
- The image tag is a commit SHA, not latest, so Git shows exactly which version runs.
- With a read-only file system, nginx needs small temporary volumes for the files it writes.
- The API is under /api on the same host, so one certificate is enough. Paths that are not listed, such as /api/metrics, are not open.
- Argo CD removes an application from its list, but without a finalizer the objects stay. I deleted the hello namespace by hand.
- A stopped cluster does not see new commits. After a start, Argo CD needs a few minutes to catch up.

## 2026-12-24 - Session 18: Automatic dev image updates

### What I did

- Added a schema to the chart that accepts only full commit SHAs as image tags
- Created a GitHub App that can write only to this repository
- Saved its key in an environment that only the main branch of the app repository can read
- Added a CI job that opens a pull request here with the new dev image tag
- Merged the first automatic pull request and saw the new version in dev 4 minutes and 4 seconds later

### What I learned

- The default token of a workflow can write only to its own repository. Another repository needs another credential.
- A GitHub App gives CI a token that lasts at most one hour. A personal token would act as me and last much longer.
- CI does not need access to the cluster. It changes Git, and Argo CD does the rest.
- An older CI run can finish after a newer one, so the job checks that its commit is still the newest.
- An action that reads a secret should be pinned to a full commit SHA, because a tag can be moved.
- Angle brackets in a command are placeholders. I saved the client ID with them and had to fix it.

## 2026-12-24 - Session 19: Promotion from dev to prod

### What I did

- Added `make promote`, which checks dev and opens a pull request that copies the dev image tag to prod
- Added a CI step that rejects a prod version that was never in dev
- Wrote a runbook for promotion and rollback
- Promoted the first version. Prod started the update 2 minutes and 25 seconds after the merge

### What I learned

- Promotion copies a tag in Git. The image is not built again, so prod gets the same image that I tested in dev.
- Merging the pull request is the approval. Git shows who approved which version and when.
- GitHub Actions cannot reach my local clusters, so the check of dev runs on my computer.
- Synced and Healthy do not prove that the app works. I still test it in the browser.
- When a hook fixes a file, I must run git add again before the commit.
- Test steps must match the real app. The first version of the runbook asked me to delete a transaction, but the app cannot do that.

## 2026-12-25 - Session 20: Prod rollback rehearsal

### What I did

- Fixed the browser tab title in the app and released it to dev and prod
- Returned prod to the previous version by reverting the promotion pull request
- Measured the rollback: 4 minutes and 35 seconds from opening the pull request to the old version being ready
- Checked that a transaction added before the rollback was still there
- Wrote a rollback runbook with the measured time

### What I learned

- A rollback is a normal pull request, so Git shows who did it, when and why.
- Most of the time is waiting for Argo CD to see the change. The pods changed in 12 seconds.
- The old images were still on the cluster, so nothing had to be downloaded.
- A rollback changes the version, not the data.
- After a rollback, dev still runs the bad version. It must be fixed before the next promotion.


## 2026-12-25 - Session 21: Phase 4 plan

### What I did

- Created the Phase 4 milestone and its seven issues
- Ordered the work: safe deploys first, then Alembic, then the column rename

### What I learned

- create_all creates missing tables, but it does not change existing ones.
- An older image can fail when the database has a newer migration. This would block a rollback, so the migration Job must handle it.
- Dev and prod read the same chart, so a risky chart change needs a setting for each environment.
- A column rename needs several releases, and each one must reach prod before the next.

## 2026-12-25 - Session 22: Migration decision and deploys without failed requests

### What I did

- Wrote ADR-004: database migrations will run in an Argo CD PreSync Job
- Added a script that sends requests during a deploy and counts the failures
- Measured three deploys in dev. Each one lost 20 of 1200 requests
- Made the old pods wait 10 seconds before they stop
- Measured again: 0 failures in three dev deploys, and 0 of 8400 requests in a prod promotion

### What I learned

- Kubernetes stops a pod and tells Traefik about it at the same time. Traefik needs about 2 seconds to notice.
- An old pod must keep answering until no new requests reach it.
- I should measure before and after a fix. A result of 0 only counts if the deploy really happened.
- The first deploy after the fix still stops old pods without the delay, so I did not count it.
- One line in the wrong place moved the security settings of the frontend to another field. The CI check was green, because Helm does not check if the fields are valid.
- An older image can fail when the database has a newer migration, so the migration Job must handle it.
