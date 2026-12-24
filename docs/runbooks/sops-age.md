# Encrypted secrets with SOPS and age

Secrets are encrypted with SOPS before they are committed. Argo CD decrypts
them in the cluster with the KSOPS plugin.

## Layout

| Item | Where | In Git |
| --- | --- | --- |
| Private key per cluster | `%USERPROFILE%\.budget-sops\dev.agekey`, `prod.agekey` | No |
| Private key in the cluster | secret `argocd/sops-age` | No |
| Public keys and rules | `.sops.yaml` | Yes |
| Encrypted secrets | `clusters/<env>/**/*.enc.yaml` | Yes |

- Dev and prod have different keys. The dev key cannot decrypt prod secrets.
- The keys are post-quantum age keys, so the public keys are very long.
- Never paste a line that starts with `AGE-SECRET-KEY` into a file in this
  repository or into a chat.

## Backup

Both private key files are saved in my password manager. Without the key,
the encrypted files cannot be read. After a rotation, replace the copy.

To restore, create the file in `%USERPROFILE%\.budget-sops` again and paste
the content from the password manager.

## Prepare the terminal

Replace `dev` with `prod` for prod in every command of this page.

```powershell
$keys = "$HOME\.budget-sops"
$env:SOPS_AGE_KEY_FILE = "$keys\dev.agekey"
$env:SOPS_EDITOR = "code --wait"
```

## Load the key into a new cluster

Do this before `make argocd-dev`. Without the secret, the repo-server pod
does not start.

```powershell
kubectl --context k3d-budget-dev create namespace argocd
kubectl --context k3d-budget-dev -n argocd create secret generic sops-age --from-file=keys.txt="$keys\dev.agekey"
```

## Add or change a secret

1. Create a file that ends with `.enc.yaml` under `clusters/dev`.
2. Encrypt it before `git add`:
   ```powershell
      sops encrypt --in-place clusters/dev/<folder>/<name>.enc.yaml
   ```
3. Add the file to `secret-generator.yaml` in the same folder.
4. Check that the values start with `ENC[`, then open a pull request.

To change an encrypted secret, do not edit the file by hand. Use:

```powershell
sops edit clusters/dev/database/db-credentials.enc.yaml
```

## Rotate a key

1. Create the new key and a file with both keys:
   ```powershell
   age-keygen -o "$keys\dev-new.agekey"
   Get-Content "$keys\dev.agekey", "$keys\dev-new.agekey" | Set-Content -Encoding ascii "$keys\dev-both.agekey"
   ```
2. Give the cluster both keys, so that old and new files work:
   ```powershell
   kubectl --context k3d-budget-dev -n argocd delete secret sops-age
   kubectl --context k3d-budget-dev -n argocd create secret generic sops-age --from-file=keys.txt="$keys\dev-both.agekey"
   kubectl --context k3d-budget-dev -n argocd rollout restart deployment argocd-repo-server
   ```
3. Replace the public key in `.sops.yaml`:
   ```powershell
   $old = age-keygen -y "$keys\dev.agekey"
   $new = age-keygen -y "$keys\dev-new.agekey"
   (Get-Content .sops.yaml -Raw).Replace($old, $new) | Set-Content .sops.yaml -NoNewline -Encoding ascii
   ```
4. Encrypt every dev file again:
   ```powershell
   $env:SOPS_AGE_KEY_FILE = "$keys\dev-both.agekey"
   Get-ChildItem clusters/dev -Recurse -Filter *.enc.yaml | ForEach-Object {
     sops updatekeys --yes $_.FullName
     sops rotate --in-place $_.FullName
   }
   ```
5. Open a pull request, merge it and check that Argo CD shows `Synced`.
6. Save `dev-new.agekey` in the password manager and replace the old files:
   ```powershell
   Move-Item -Force "$keys\dev-new.agekey" "$keys\dev.agekey"
   Remove-Item "$keys\dev-both.agekey"
   ```
7. Repeat step 2 with `dev.agekey`, so that the cluster has only the new key.

## If a private key leaks

The Git history is public and still holds files that the old key can open.
A new key is not enough.

1. Rotate the key.
2. Change every password that was encrypted with the old key, also in the
   system that uses it.
