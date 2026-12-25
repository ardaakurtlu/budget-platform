# Working guide for Claude

## Project
- Platform repository for the personal-budget-tracker app (React, FastAPI, PostgreSQL).
- This is a DevOps learning project. The owner manages it and does the work.
- Roadmap: https://claude.ai/artifact/WSdLXoo3ysuDXDutEeMRrC

## Language
- Chat with the owner in Turkish.
- Write everything in this repository and on GitHub in English.

## Hard rules
- Never suggest anything that can cost money. No paid services, no domains.
- AWS is used on the Free plan only. Never upgrade the plan, activate advanced
  AWS features, join another organization or set up Control Tower. AWS created
  an organization and IAM Identity Center at sign-up. Do not change them.
- Use the AWS profile `budget-readonly` for checks.
- Destroy cloud resources at the end of each working day. The only exceptions
  are the Terraform state bucket and the free IAM roles in
  `infra/github-actions`, which CI needs. They must stay.
- Never put secrets in this repository or in chat.

## How to teach
- The owner creates files, commits, pushes and merges. Claude explains and
  checks read-only, unless the owner asks for more.
- Show the target file path or terminal above every code block.
- Give small, detailed steps and explain what each command does.
- Provide ready English text for issues, pull requests and the learning log.
- The owner uses VS Code and its PowerShell terminal on Windows.

## Workflow
- Branch, commit, push, pull request, review, squash merge, delete branch.
- Use Conventional Commits. Direct pushes to main are blocked.

## Working with Gemini
- Use the local agy CLI with the model gemini-4-neon-medium.
- Gemini drafts long boilerplate and the failure scenarios.
- Ask it for a second opinion only on security or cost decisions.
- Verify its facts before using them.

## Current status
Update this section at the end of every session.
- Done: Session 1 (repository skeleton, templates, main branch protection),
  Session 2 (labels, milestones, project board, issues #3-#14),
  Session 3 (toolchain and pre-commit #3, required CI check #4),
  Session 4 (ADR-001 local k3d and AWS Free plan #5, ADR-002
  CloudNativePG #6), Session 5 (app readiness audit #7), Session 6 (AWS
  account security and budget alerts #8), Session 7 (dev k3d cluster #9),
  Session 8 (Terraform remote state #10), Session 9 (Terraform plan, apply
  and drift checks in CI #11), Session 10 (ADR-003 separate dev and prod
  clusters #12), Session 11 (trusted HTTPS with cert-manager and a local
  CA #13), Session 12 (separate admin and read-only cluster access #14),
  Session 13 (app gaps closed in personal-budget-tracker #7-#11, Phase 3
  milestone and issues #37-#43), Session 14 (Argo CD with app-of-apps on dev
   and prod #37), Session 15 (encrypted secrets with SOPS and age #38),
    Session 16 (PostgreSQL with CloudNativePG on dev and prod #39),
  Session 17 (the app as a Helm chart on dev and prod #40), Session 18
  (automatic dev image update pull requests from the app CI #41), Session 19
    (promotion from dev to prod by pull request #42), Session 20 (prod rollback
    rehearsal through Git #43), Session 21 (Phase 4 milestone and issues),
  Session 22 (ADR-004 for database migrations #71, deploys without failed
  requests #72).
- Phase 3 is complete, with an architecture diagram in the README (#48).
- Next: Session 23: Alembic migrations in personal-budget-tracker (#73).
- Open app gaps: none.
