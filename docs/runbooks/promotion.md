# Promote a release from dev to prod

Prod runs only versions that were in dev first. A person approves every
promotion by merging a pull request.

## Before you start

- The dev cluster is running and the image update pull request is merged.
- You are signed in to GitHub: `gh auth status`
- You have no uncommitted changes.

## Promote

1. Open `https://dev.budget.localhost:8443`. Add a transaction, reload the
   page and check that it is still there.
2. Open the promotion pull request:
   ```powershell
   make promote
   ```
   The command stops if dev is not healthy or does not run the version on
   `main`.
3. In the pull request, read the application changes and tick the test box.
4. Wait for the `checks` job, then squash merge and delete the branch.

## Check prod

1. If memory is low, stop dev first. Then start prod:
   ```powershell
   k3d cluster stop budget-dev
   k3d cluster start budget-prod
   ```
2. Wait a few minutes until `budget-tracker` is `Synced` and `Healthy`:
   ```powershell
   kubectl --context budget-prod-viewer -n argocd get applications.argoproj.io
   ```
3. Check that both images use the new version:
   ```powershell
   kubectl --context budget-prod-viewer -n budget get deployments -o wide
   ```
4. Open `https://prod.budget.localhost:9443` and test it.

## Roll back

1. Open the merged promotion pull request on GitHub and select **Revert**.
2. Merge the new pull request. Argo CD goes back to the old version.
3. Check prod again.

Do not use `kubectl` to roll back. Argo CD reverts manual changes.
A rollback changes only the images. It does not undo database changes.
