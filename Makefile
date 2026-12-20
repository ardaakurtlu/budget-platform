DEV_CONFIG := infra/k3d/dev.yaml
DEV_CONTEXT := k3d-budget-dev

.PHONY: cluster-dev cluster-dev-delete

cluster-dev:
	k3d cluster create --config $(DEV_CONFIG)
	kubectl --context $(DEV_CONTEXT) wait --for=condition=Ready nodes --all --timeout=120s

cluster-dev-delete:
	k3d cluster delete --config $(DEV_CONFIG)
