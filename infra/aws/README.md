# AWS account guardrails

These files were applied once with the AWS CLI. They are not managed by Terraform yet.

| File | Purpose |
| --- | --- |
| `monthly-budget.json` | Monthly budget of $5 that ignores credits. Emails are sent above 20% and 100%. |
| `readonly-trust-policy.json` | Lets only the account owner role use `budget-platform-readonly`. Replace `ACCOUNT_ID` before use. |

The role has the AWS managed policies `ViewOnlyAccess` and `AWSBillingReadOnlyAccess`.

## Daily use

Use the read-only profile for checks:

```powershell
aws sts get-caller-identity --profile budget-readonly
```

Check the plan and the remaining credit:

```powershell
aws freetier get-account-plan-state --region us-east-1 --profile budget-readonly
```

Use the administrator profile only to make changes.
A budget alert can arrive late and does not stop any resource.
