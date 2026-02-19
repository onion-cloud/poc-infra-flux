.PHONY: bootstrap cluster zot flux load sync clean base-infra platform-infra

# Variables

CLUSTER_NAME = infra-poc
KIND_CONFIG = bootstrap/kind/kind-config.yaml
REGISTRY_INTERNAL = zot:5000
REGISTRY_EXTERNAL = localhost:5000

bootstrap: zot cluster cilium flux platform-infra

network: 
	@echo "🕸️ Add airgap network"
	@./bootstrap/network/create.sh

cluster: zot
	@echo "🚀 Orchestrating Kind cluster: $(CLUSTER_NAME)..."
	@./bootstrap/kind/create-cluster.sh

cilium: cluster
	@echo "🕸️ Installing Cilium CNI..."
	@./bootstrap/cilium/install-cilium.sh

zot: network
	@echo "📦 Installing Zot Registry..."
	@./bootstrap/zot/install-zot.sh

flux: cluster
	@echo "🔧 Bootstrapping FluxCD..."
	@./bootstrap/flux/bootstrap-flux.sh


platform-infra:
	@echo "📦 Pushing platform infrastructure to Zot..."
	@$(MAKE) load DIR=infrastructure/platform REPO=cd/platform
	@echo "🔄 Configuring Flux OCIRepository for platform..."
	@flux create source oci platform-source \
		--url=oci://$(REGISTRY_INTERNAL)/cd/platform \
		--tag=latest \
		--insecure=true \
		--interval=1m \
		--export > bootstrap/flux/platform-source.yaml
	@kubectl apply -f bootstrap/flux/platform-source.yaml
	@flux create kustomization platform-infra \
		--source=OCIRepository/platform-source \
		--path="./" \
		--prune=true \
		--interval=1m \
		--export > bootstrap/flux/platform-kustomization.yaml
	@kubectl apply -f bootstrap/flux/platform-kustomization.yaml

client-infra:
	@if [ -z "$(CLIENT)" ]; then echo "❌ Error: CLIENT variable is required (e.g., make client-infra CLIENT=demo)"; exit 1; fi
	@echo "📦 Pushing client infrastructure for $(CLIENT) to Zot..."
	@$(MAKE) load DIR=infrastructure/clients/$(CLIENT) REPO=cd/clients/$(CLIENT)
	@echo "🔄 Configuring Flux OCIRepository for client $(CLIENT)..."
	@flux create source oci client-$(CLIENT)-source \
		--url=oci://$(REGISTRY_INTERNAL)/cd/clients/$(CLIENT) \
		--tag=latest \
		--insecure=true \
		--interval=1m \
		--export > bootstrap/flux/client-$(CLIENT)-source.yaml
	@kubectl apply -f bootstrap/flux/client-$(CLIENT)-source.yaml
	@flux create kustomization client-$(CLIENT)-infra \
		--source=OCIRepository/client-$(CLIENT)-source \
		--path="./" \
		--prune=true \
		--interval=1m \
		--depends-on=platform-infra \
		--export > bootstrap/flux/client-$(CLIENT)-kustomization.yaml
	@kubectl apply -f bootstrap/flux/client-$(CLIENT)-kustomization.yaml



load:
	@echo "📦 Packaging and pushing $(DIR) to repository $(REPO)..."
	@./scripts/package-and-push.sh $(DIR) $(REPO)

sync:
	@echo "🔄 Forcing Flux reconciliation..."
	@flux reconcile source oci platform-source
	@flux reconcile kustomization platform-infra

clean:
	@echo "🗑️ Destroying cluster $(CLUSTER_NAME)..."
	@kind delete cluster --name $(CLUSTER_NAME)
	@echo "🛑 Stopping Zot container..."
	@docker compose -f bootstrap/zot/docker-compose.yaml down
	@./bootstrap/network/remove.sh
	@find . -name ".last_push_hash" -delete
	@echo "✨ Environment cleaned."

clean-volumes: clean
	@docker compose -f bootstrap/zot/docker-compose.yaml down -v
	@echo "✨ Volumes cleaned."

