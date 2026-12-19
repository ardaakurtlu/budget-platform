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
