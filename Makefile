DEV_CONFIG := infra/k3d/dev.yaml
DEV_CONTEXT := k3d-budget-dev
PROD_CONFIG := infra/k3d/prod.yaml
PROD_CONTEXT := k3d-budget-prod
CERT_MANAGER_VERSION := v1.21.4
CERT_MANAGER_VALUES := clusters/common/cert-manager/values.yaml
RBAC_DIR := clusters/common/rbac

.PHONY: cluster-dev cluster-dev-delete cluster-prod cluster-prod-delete cert-manager-dev cert-manager-prod rbac-dev rbac-prod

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
