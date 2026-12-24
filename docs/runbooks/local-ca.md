# Local certificate authority

The clusters serve HTTPS with certificates from our own CA. cert-manager
issues and renews the server certificates. People handle the CA by hand.

## Layout

| Item | Where | In Git |
| --- | --- | --- |
| Root CA key (encrypted with a passphrase) | `%USERPROFILE%\.budget-ca\root-ca.key` | No |
| Root CA certificate (valid 3 years) | `%USERPROFILE%\.budget-ca\root-ca.crt` | No |
| Intermediate CA key and certificate per cluster (valid 1 year) | `%USERPROFILE%\.budget-ca\dev-ca.*`, `prod-ca.*` | No |
| OpenSSL settings | `infra/pki/ca.cnf` | Yes |
| ClusterIssuer | `clusters/common/cert-manager/cluster-issuer.yaml` | Yes |

- The root key never enters a cluster. Each cluster holds only its own
  intermediate key, in the secret `cert-manager/budget-ca`.
- Every CA may sign only `budget.localhost` and its subdomains, and no IP
  addresses (name constraints).
- Only the root certificate is trusted, in the Windows store
  `Cert:\CurrentUser\Root`. Chrome and Edge use this store.
- The passphrase of the root key is in my password manager.

## Prepare the terminal

```powershell
$ca = "$HOME\.budget-ca"
Set-Alias openssl "C:\Program Files\Git\usr\bin\openssl.exe"
```

## Load the CA into a new cluster

Do this after `make cluster-dev` (or prod) and `make cert-manager-dev`.
Replace `dev` with `prod` for the prod cluster.

```powershell
Get-Content "$ca\dev-ca.crt", "$ca\root-ca.crt" | Set-Content -Encoding ascii "$ca\dev-ca-chain.crt"
kubectl --context k3d-budget-dev -n cert-manager create secret tls budget-ca --cert "$ca\dev-ca-chain.crt" --key "$ca\dev-ca.key"
kubectl --context k3d-budget-dev apply -f clusters/common/cert-manager/cluster-issuer.yaml
kubectl --context k3d-budget-dev get clusterissuer budget-ca
```

The ClusterIssuer must show `READY True`.

## Create or renew an intermediate CA

The intermediate certificates expire on 2027-12-21. Renew them before
that date. The signing step (`openssl x509 -req`) asks for the root passphrase.

```powershell
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$ca\dev-ca.key"
openssl req -new -key "$ca\dev-ca.key" -subj "/CN=Budget Platform Dev Intermediate CA/O=budget-platform" -out "$ca\dev-ca.csr"
openssl x509 -req -in "$ca\dev-ca.csr" -CA "$ca\root-ca.crt" -CAkey "$ca\root-ca.key" -CAserial "$ca\root-ca.srl" -days 365 -sha256 -extfile infra/pki/ca.cnf -extensions intermediate_ca -out "$ca\dev-ca.crt"
openssl verify -CAfile "$ca\root-ca.crt" "$ca\dev-ca.crt"
```

Then replace the secret in the cluster:

```powershell
kubectl --context k3d-budget-dev -n cert-manager delete secret budget-ca
```

Then run the steps in "Load the CA into a new cluster" again.

## Check a site

Open https://dev.budget.localhost:8443 or https://prod.budget.localhost:9443
in Chrome. There must be no warning. The certificate viewer must show
Root CA, then the cluster's intermediate CA, then the site name.

```powershell
kubectl --context k3d-budget-dev -n budget get certificate
kubectl --context k3d-budget-dev -n budget describe certificate budget-tls
```

## If a CA key leaks

There is no revocation list. Remove the trust and build a new CA.

1. Remove the root from Windows:
   ```powershell
   Get-ChildItem Cert:\CurrentUser\Root | Where-Object Subject -like "*Budget Platform*" | Remove-Item
   ```
2. Delete the folder `%USERPROFILE%\.budget-ca`.
3. Create a new root and new intermediates, trust the new root and load
   each cluster again.

If only an intermediate key leaks, the damage is limited to
`budget.localhost`. Still replace that intermediate.
