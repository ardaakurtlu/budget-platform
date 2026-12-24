"""Open a pull request that moves the version running in dev to prod."""

import json
import re
import subprocess
import sys

DEV_VALUES = "apps/budget-tracker/values-dev.yaml"
PROD_VALUES = "apps/budget-tracker/values-prod.yaml"
DEV_CONTEXT = "budget-dev-viewer"
BRANCH = "deploy/prod-image"
APP_URL = "https://github.com/ardaakurtlu/personal-budget-tracker"
TAG_LINE = re.compile(r"^  tag: ([0-9a-f]{40})$", re.MULTILINE)


def run(*command):
    """Run a command and return its output. Stop the script if it fails."""
    result = subprocess.run(
        command, stdout=subprocess.PIPE, encoding="utf-8", check=False
    )
    if result.returncode != 0:
        sys.exit(f"Failed: {' '.join(command[:3])}")
    return result.stdout.strip()


def read_tag(path):
    """Return the one version that both images use on main."""
    tags = TAG_LINE.findall(run("git", "show", f"origin/main:{path}"))
    if len(tags) != 2 or tags[0] != tags[1]:
        sys.exit(f"Expected the same image tag twice in {path}")
    return tags[0]


def check_dev(tag):
    """Stop unless dev is healthy and really runs this version."""
    kubectl = ("kubectl", "--context", DEV_CONTEXT, "--request-timeout=10s")
    app = json.loads(
        run(*kubectl, "-n", "argocd", "get", "applications.argoproj.io",
            "budget-tracker", "-o", "json")
    )
    sync = app["status"]["sync"]["status"]
    health = app["status"]["health"]["status"]
    if (sync, health) != ("Synced", "Healthy"):
        sys.exit(f"dev is not ready: {sync}, {health}")

    images = run(
        *kubectl, "-n", "budget", "get", "deployments",
        "budget-api", "budget-frontend",
        "-o", "jsonpath={.items[*].spec.template.spec.containers[*].image}",
    ).split()
    if len(images) != 2 or any(not i.endswith(f":{tag}") for i in images):
        sys.exit("dev does not run the version on main yet. Wait for Argo CD.")


def main():
    if run("git", "status", "--porcelain"):
        sys.exit("Commit or remove your local changes first.")
    run("git", "fetch", "origin", "main")

    new = read_tag(DEV_VALUES)
    old = read_tag(PROD_VALUES)
    if new == old:
        sys.exit("prod already uses the dev version.")
    if run("gh", "pr", "list", "--head", BRANCH, "--json", "number", "--jq", ".[].number"):
        sys.exit("A promotion pull request is already open. Merge or close it first.")
    check_dev(new)
    print(f"dev is healthy. Promoting {old[:7]} -> {new[:7]}")

    run("git", "switch", "--no-track", "-C", BRANCH, "origin/main")
    with open(PROD_VALUES, encoding="utf-8") as file:
        text = file.read()
    with open(PROD_VALUES, "w", encoding="utf-8", newline="\n") as file:
        file.write(TAG_LINE.sub(f"  tag: {new}", text))

    title = f"chore: promote {new[:7]} to prod"
    body = f"""## What changed

The prod API and frontend images move to the version that runs in dev.

Application changes: {APP_URL}/compare/{old}...{new}

## Why

This version works in dev and is ready for prod.

## How it was tested

- Argo CD showed dev as Synced and Healthy with this version
- [ ] I added a transaction in dev and it was still there after a reload

## Risks and rollback

Prod changes a few minutes after the merge. Revert this pull request to go back.
"""
    run("git", "commit", "-m", title, "--", PROD_VALUES)
    run("git", "push", "--force", "origin", BRANCH)
    print(run("gh", "pr", "create", "--base", "main", "--head", BRANCH,
              "--title", title, "--body", body))
    run("git", "switch", "main")


if __name__ == "__main__":
    main()
