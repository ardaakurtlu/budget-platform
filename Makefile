DEV_CONFIG := infra/k3d/dev.yaml
DEV_CONTEXT := k3d-budget-dev
PROD_CONFIG := infra/k3d/prod.yaml
PROD_CONTEXT := k3d-budget-prod

.PHONY: cluster-dev cluster-dev-delete cluster-prod cluster-prod-delete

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
