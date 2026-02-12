# Infrastructure POC

This repository contains a Proof of Concept (POC) for a GitOps-driven infrastructure platform using **Kind**, **Zot**, and **FluxCD**.

## 🏗 Architecture

- **Cluster**: Local Kubernetes cluster managed by [Kind](https://kind.sigs.k8s.io/).
- **Registry**: [Zot Registry](https://zotregistry.dev/) running as an external Docker container alongside Kind.
  - Acts as a **Virtual Registry**, transparently proxying and caching images from Docker Hub, GHCR, Quay, and GCR.
  - **Internal URL**: `http://zot:5000` (accessible from Kind nodes).
  - **External URL**: `http://localhost:5000` (accessible from host).
- **GitOps**: [FluxCD](https://fluxcd.io/) managing infrastructure and applications via OCI artifacts.
- **OCI Workflow**: Infrastructure state is packaged as OCI artifacts and pushed to Zot.

## 🚀 Prerequisites

- Docker
- [Kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)
- [Flux CLI](https://fluxcd.io/flux/installation/#install-the-flux-cli)
- `make`

## 🛠 Bootstrap

To start the environment from scratch:

```bash
make clean        # Cleans up cluster and stops Zot container
make bootstrap    # Starts Zot, creates Kind cluster, installs Flux, and deploys platform infra
```

This will:
1. Start the **Zot** container on the `kind` network.
2. Create the **Kind** cluster (configured to use Zot as a global registry mirror).
3. Install **FluxCD** components (pulling images via Zot).
4. Package and push the **Platform** infrastructure to Zot.
5. Apply the Flux `OCIRepository` and `Kustomization` for the platform.

## 📦 Usage

### Managing Platform Infrastructure

The platform layer includes core components (Cert-Manager, Metrics Server, NetworkPolicies).

```bash
make platform-infra
```

### Managing Client Infrastructure

Clients are multi-tenant applications/configurations.

```bash
make client-infra CLIENT=<client-name>
```

Example (Deploy Demo App):
```bash
make client-infra CLIENT=demo-app
```

### Cleaning Up

```bash
make clean          # Stops cluster and Zot (preserves volumes)
make clean-volumes  # Stops cluster and Zot, AND removes Zot storage
```

## � Documentation

Detailed documentation is available in the `docs/` directory:

- [Architecture Overview](docs/architecture.md)
- [Getting Started / Bootstrap](docs/getting-started.md)
- [Operational Guides](docs/operational-guides.md)

## �📂 Project Structure


```
├── bootstrap/          # Bootstrap scripts and configurations
│   ├── flux/           # Flux bootstrap scripts
│   ├── kind/           # Kind cluster configuration
│   └── zot/            # Zot Docker Compose and config
├── infrastructure/     # Kubernetes manifests
│   ├── platform/       # Core platform services (Cert-Manager, etc.)
│   └── clients/        # Client-specific configurations
├── scripts/            # Helper scripts (OCI packaging, etc.)
└── Makefile            # Automation entry points
```

## 🛡 Security & Networking

- **NetworkPolicies**: Default-deny policies are applied to ensure secure namespace isolation.
- **Registry Mirroring**: All image pulls in the cluster are forced through Zot (`http://zot:5000/image/virtual`), ensuring efficient caching and control.

## 📊 Monitoring & Observability

The platform includes a comprehensive monitoring stack in the `monitoring` namespace:

### Components

- **Victoria Metrics**: Time-series database for metrics storage (14-day retention)
- **Victoria Logs**: Log aggregation and storage
- **OpenTelemetry Collector**: Unified telemetry collection (metrics and logs)

### Configuration Notes

#### OTEL Collector
- Deployed as a DaemonSet to collect from all nodes
- **Metrics**: Scraped via Prometheus receiver and exported to Victoria Metrics
- **Logs**: Collected from `/var/log/pods` using filelog receiver with CRI log parsing
- Exports to Victoria Logs via Elasticsearch-compatible API

#### Victoria Metrics
- Runs on dedicated monitoring node with taint `dedicated=monitoring:NoSchedule`
- Uses `nodeSelector` (not node affinity) to ensure compatibility with `WaitForFirstConsumer` storage class
- Persistent storage via PVC with `standard` storage class

### Admission Plugins

The cluster is configured with comprehensive admission control:
- **Security**: `NodeRestriction`, `PodSecurity`, `PodNodeSelector`
- **Resource Management**: `ResourceQuota`, `LimitRanger`, `DefaultStorageClass`
- **Validation**: `MutatingAdmissionWebhook`, `ValidatingAdmissionWebhook`
- **Storage**: `PersistentVolumeClaimResize`, `StorageObjectInUseProtection`
- **Certificates**: `CertificateApproval`, `CertificateSigning`, `CertificateSubjectRestriction`
- **Lifecycle**: `NamespaceLifecycle`, `ServiceAccount`, `DefaultTolerationSeconds`
- **Networking**: `DefaultIngressClass`
- **Advanced**: `Priority`, `RuntimeClass`, `ClusterTrustBundleAttest`
