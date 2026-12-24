DEV_CONFIG := infra/k3d/dev.yaml
DEV_CONTEXT := k3d-budget-dev
PROD_CONFIG := infra/k3d/prod.yaml
PROD_CONTEXT := k3d-budget-prod
CERT_MANAGER_VERSION := v1.21.4
CERT_MANAGER_VALUES := clusters/common/cert-manager/values.yaml
RBAC_DIR := clusters/common/rbac
ARGOCD_VERSION := 10.20.13
ARGOCD_VALUES := clusters/common/argocd/values.yaml

.PHONY: cluster-dev cluster-dev-delete cluster-prod cluster-prod-delete cert-manager-dev cert-manager-prod rbac-dev rbac-prod argocd-dev argocd-prod gitops-dev gitops-prod promote

cluster-dev:
	k3d cluster create --config $(DEV_CONFIG)
	kubectl --context $(DEV_CONTEXT) wait --for=condition=Ready nodes --all --timeout=120s

cluster-dev-delete:
	k3d cluster delete --config $(DEV_CONFIG)

cluster-prod:
	k3d cluster create --config $(PROD_CONFIG)
	kubectl --context $(PROD_CONTEXT) wait --for=condition=Ready nodes --all --timeout=120s

cluster-prod-delete:
	k3d cluster delete --config $(PROD_CONFIG)

cert-manager-dev:
	helm upgrade --install cert-manager cert-manager \
		--repo https://charts.jetstack.io --version $(CERT_MANAGER_VERSION) \
		--namespace cert-manager --create-namespace \
		--values $(CERT_MANAGER_VALUES) \
		--kube-context $(DEV_CONTEXT) --wait

cert-manager-prod:
	helm upgrade --install cert-manager cert-manager \
		--repo https://charts.jetstack.io --version $(CERT_MANAGER_VERSION) \
		--namespace cert-manager --create-namespace \
		--values $(CERT_MANAGER_VALUES) \
		--kube-context $(PROD_CONTEXT) --wait

rbac-dev:
	kubectl --context $(DEV_CONTEXT) apply -f $(RBAC_DIR)

rbac-prod:
	kubectl --context $(PROD_CONTEXT) apply -f $(RBAC_DIR)

argocd-dev:
	helm upgrade --install argocd argo-cd \
		--repo https://argoproj.github.io/argo-helm --version $(ARGOCD_VERSION) \
		--namespace argocd --create-namespace \
		--values $(ARGOCD_VALUES) \
		--kube-context $(DEV_CONTEXT) --wait --timeout 10m

argocd-prod:
	helm upgrade --install argocd argo-cd \
		--repo https://argoproj.github.io/argo-helm --version $(ARGOCD_VERSION) \
		--namespace argocd --create-namespace \
		--values $(ARGOCD_VALUES) \
		--kube-context $(PROD_CONTEXT) --wait --timeout 10m

gitops-dev:
	kubectl --context $(DEV_CONTEXT) apply -f clusters/dev/root.yaml

gitops-prod:
	kubectl --context $(PROD_CONTEXT) apply -f clusters/prod/root.yaml


promote:
	python scripts/promote.py
