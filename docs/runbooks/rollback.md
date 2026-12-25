# Roll back prod

Use this when a new version in prod is bad and the previous version was good.
The rollback is a Git revert. Argo CD does the rest.

## Before you start

- A rollback changes only the images. It does not undo database changes.
  If the new version changed the database structure, first check that the old
  version can work with it.
- Do not use `kubectl` to roll back. Argo CD reverts manual changes.

## Roll back

1. Open the merged `chore: promote ... to prod` pull request on GitHub and
   select **Revert**.
2. Set the title to `revert: promote <version> to prod` and write the reason.
3. Wait for the `checks` job, then squash merge. Use the same title in the
   merge box, because GitHub suggests a different one. Delete the branch.
4. Watch the pods change. This can take about 4 minutes to start:
   ```powershell
   kubectl --context budget-prod-viewer -n budget get pods --watch
   ```

## Check prod

1. `budget-tracker` is `Synced` and `Healthy`:
   ```powershell
   kubectl --context budget-prod-viewer -n argocd get applications.argoproj.io
   ```
2. Both images use the old version:
   ```powershell
   kubectl --context budget-prod-viewer -n budget get deployments -o wide
   ```
3. Open `https://prod.budget.localhost:9443`, reload with Ctrl+F5 and check
   that the transactions are still there.

The pod change should not lose requests. An old pod waits 10 seconds before it
stops (`shutdownDelaySeconds` in the chart). To measure it, start
`python scripts/check_deploy.py prod --seconds 420` before the merge.

## After the rollback

Dev still runs the bad version, so `make promote` would bring it back to prod.
Fix or revert the change in personal-budget-tracker first. Then update dev,
test it and promote the new version.

## Measured time

Rehearsal on 2026-12-24, from `5f5c224` back to `08914c5`:

| Step | Time |
| --- | --- |
| Open the revert pull request, pass the checks and merge | 39 s |
| Argo CD sees the change in Git | 3 min 44 s |
| The old version is ready | 12 s |
| **Total** | **4 min 35 s** |

The old images were still on the cluster. On a new cluster the download adds
time.
