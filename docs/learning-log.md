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
