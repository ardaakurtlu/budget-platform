# Cluster access

Each cluster has two kinds of kubectl access. Daily checks use the
read-only context. Admin access is used only on purpose, with `--context`.

| Context | Who | Can do |
| --- | --- | --- |
| `budget-dev-viewer`, `budget-prod-viewer` | `arda-viewer`, group `budget-viewers` | Read most objects. No secrets, no changes. |
| `k3d-budget-dev`, `k3d-budget-prod` | k3d admin (`system:masters`) | Everything |

- The ClusterRoleBinding `budget-viewers` gives the group the built-in
  ClusterRole `view`: `clusters/common/rbac/viewers.yaml`.
- The viewer identity is a client certificate signed by the cluster.
  `CN` is the user name and `O` is the group.
- The certificate is valid for 30 days. A client certificate cannot be
  revoked, so it is short-lived. To cut access at once, delete the
  ClusterRoleBinding.
- Certificates and keys live only inside `~/.kube/config`, never in Git.
- k3d does not switch the current context (`switchCurrentContext: false`).

## Set up or renew viewer access

Do this after `make cluster-dev` (or prod), or when kubectl as viewer
returns `Unauthorized`. Set `$c` to `dev` or `prod`.

```powershell
make rbac-dev
$c = "dev"
$dir = "$HOME\.kube\budget"
New-Item -ItemType Directory -Force $dir | Out-Null
Set-Alias openssl "C:\Program Files\Git\usr\bin\openssl.exe"
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$dir\$c-viewer.key"
openssl req -new -key "$dir\$c-viewer.key" -subj "/CN=arda-viewer/O=budget-viewers" -out "$dir\$c-viewer.csr"
$req = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$dir\$c-viewer.csr"))
@"
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: arda-viewer-$c
spec:
  request: $req
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 2592000
  usages:
    - client auth
"@ | kubectl --context k3d-budget-$c apply -f -
kubectl --context k3d-budget-$c certificate approve arda-viewer-$c
$crt = kubectl --context k3d-budget-$c get csr arda-viewer-$c -o jsonpath='{.status.certificate}'
[IO.File]::WriteAllBytes("$dir\$c-viewer.crt", [Convert]::FromBase64String($crt))
openssl x509 -in "$dir\$c-viewer.crt" -noout -subject -enddate
kubectl config set-credentials budget-$c-viewer --client-certificate "$dir\$c-viewer.crt" --client-key "$dir\$c-viewer.key" --embed-certs=true
kubectl config set-context budget-$c-viewer --cluster k3d-budget-$c --user budget-$c-viewer
kubectl --context k3d-budget-$c delete csr arda-viewer-$c
Remove-Item "$dir\$c-viewer.*"
```

Replace `make rbac-dev` with `make rbac-prod` for the prod cluster.

## Check the access

```powershell
kubectl --context budget-dev-viewer auth whoami
kubectl --context budget-dev-viewer get pods -A
kubectl --context budget-dev-viewer auth can-i delete pods -A
kubectl --context budget-dev-viewer -n cert-manager get secret budget-ca
```

The user is `arda-viewer`, pods are listed, `can-i` says `no`, and the
secret request is `Forbidden`.
