# Architecture Overview

## 🏗 High-Level Design

The infrastructure is built on a **GitOps-driven**, **OCI-centric** architecture designed for resilience and sovereignty.

### Components

1.  **Kubernetes Engine**: [Kind](https://kind.sigs.k8s.io/) (Kubernetes in Docker).
    *   Version: v1.32.2
    *   Role: Local development and testing cluster.
2.  **Artifact Registry**: [Zot](https://zotregistry.dev/).
    *   **Deployment**: Runs as a sidecar Docker container (`zot`) on the same Docker network (`kind`) as the cluster nodes.
    *   **Role**:
        *   **Virtual Registry**: Proxies and caches images from upstream registries (Docker Hub, GHCR, Quay, GCR, K8s).
        *   **OCI Storage**: Stores infrastructure manifests packaged as OCI artifacts.
3.  **GitOps Controller**: [FluxCD](https://fluxcd.io/).
    *   Role: Reconciles the cluster state from OCI artifacts stored in Zot.

## 🔄 Data Flow

1.  **OCI Packaging**:
    *   Scripts (`scripts/package-and-push.sh`) package Kubernetes manifests (Kustomize overlays) into OCI artifacts.
    *   These are pushed to Zot (e.g., `localhost:5000/cd/platform:latest`).
2.  **Cluster Reconciliation**:
    *   Flux `OCIRepository` resources watch the Zot registry.
    *   When a new artifact is detected, Flux fetches it and applies the manifests using `Kustomization` resources.
3.  **Image Pulling**:
    *   The Kind cluster is configured (via `containerdConfigPatches`) to use Zot as a global mirror.
    *   Any pod requesting `docker.io/library/alpine` is transparently redirected to `http://zot:5000/v2/mirror/dockerhub/library/alpine`.

## 🛡 Security & Networking

### Zot Sidecar Pattern
Instead of running Zot inside the cluster (which creates a circular dependency for bootstrapping), Zot runs alongside it.
*   **Internal Access**: Components inside the cluster (Nodes, Flux) reach Zot via `http://zot:5000`.
*   **External Access**: Developers push artifacts via `http://localhost:5000`.

### NetworkPolicies
*   **Default Deny**: A `default-deny` NetworkPolicy is applied to lock down all namespaces by default.
*   **Allow Rules**: Explicit policies allow Flux to communicate with the API server and Zot.
