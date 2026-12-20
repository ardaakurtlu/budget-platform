# ADR-001: Local k3d clusters and the AWS Free plan only

- Status: Accepted
- Date: 2026-12-19

## Context

The platform needs a `dev` and a `prod` Kubernetes environment for about 20 weeks.
This is a learning project with one owner, and it must not cost any money.
The AWS account is on the Free plan and has $100 of credit.

## Options considered

### Option 1: Local k3d clusters, with AWS for short sessions

- Good: The clusters cost nothing and can be rebuilt at any time.
- Good: The AWS credit is kept for Terraform state and the AWS phase.
- Bad: The clusters stop when the computer is off.
- Bad: Local clusters do not teach cloud networking, load balancers or IAM.

### Option 2: An Amazon EKS cluster that runs all the time

- Good: It is closest to a real company environment.
- Bad: The control plane costs $0.10 per hour, about $72 for 30 days.
  The credit would last about 41 days, even before paying for nodes.

### Option 3: k3s on an EC2 instance that runs all the time

- Good: It has no control plane fee and is reachable when the computer is off.
- Bad: The instance, disk and public IPv4 address use credit all the time.
- Bad: We would have to patch and protect a public server from the first day.

### Option 4: Local clusters only, without AWS

- Good: It is the simplest option and has no cloud risk.
- Bad: The project would not cover remote state, cloud IAM or cloud networking.

## Decision

We choose option 1. The `dev` and `prod` environments run on local k3d clusters.
AWS is used only for Terraform state and for short sessions in the AWS phase.
The main reason is cost: an always-on cluster would use the credit too early.

Rules for AWS:

- Never upgrade the account to the Paid plan.
- Never activate advanced AWS features. This needs the Paid plan and cannot be undone.
- Never join another organization or set up Control Tower. Both upgrade the account.
- Do not change the organization and IAM Identity Center instance that AWS
  created at sign-up. They did not move the account off the Free plan.
- Destroy compute and network resources at the end of each working day.
- Never keep the only copy of anything in AWS.

## Consequences

- Clusters are temporary, so everything must be rebuilt from Git.
- There is no 24/7 uptime. Availability is measured only while the clusters run.
- Both clusters share one computer, so memory is limited and a disk failure
  affects `dev` and `prod` together.
- Main risk: the Free plan ends after six months, or earlier if the credit runs
  out. The account then closes, and AWS deletes its content after 90 days.
  We keep a local copy of the Terraform state and check the credit regularly.
- If the project is delayed, the AWS phase must move forward in the plan.

## Review this decision when

- The computer cannot run both clusters.
- Less than $50 of credit remains before the AWS phase starts.
- The AWS phase is planned for a date after the Free plan ends.

## Sources

- [AWS: Choosing a plan](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier-plans.html)
- [AWS Free Tier FAQs](https://aws.amazon.com/free/free-tier-faqs/)
- [Amazon EKS pricing](https://aws.amazon.com/eks/pricing/)
