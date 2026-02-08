# Getting Started / Bootstrap Guide

## Prerequisites

*   **Docker**: Container runtime.
*   **Kind**: Kubernetes in Docker CLI.
*   **Flux CLI**: Command-line tool for FluxCD.
*   **Make**: Build automation tool.

## Bootstrap Sequence

The bootstrap process is fully automated via the `Makefile`.

### 1. Clean Slate
Ensure a clean environment to avoid conflicts.
```bash
make clean
```
*   Deletes the Kind cluster.
*   Stops and removes the Zot container.

### 2. Full Bootstrap
Initializes the entire platform.
```bash
make bootstrap
```
**What happens:**
1.  **`zot` target**:
    *   Creates the `kind` Docker network if missing.
    *   Starts Zot using `docker compose`.
    *   Waits for Zot to be healthy on port 5000.
2.  **`cluster` target**:
    *   Creates the Kind cluster attached to the `kind` network.
    *   Configures `containerd` to mirror all registries to Zot.
3.  **`flux` target**:
    *   Installs FluxCD components into the cluster.
    *   Flux images are pulled via the Zot mirror.
4.  **`platform-infra` target**:
    *   Packages `infrastructure/platform` manifests.
    *   Pushes the artifact to `zot/cd/platform`.
    *   Creates Flux `OCIRepository` and `Kustomization` to deploy the platform layer.

### 3. Deploy Clients
Deploy a specific client configuration (e.g., `demo-app`).
```bash
make client-infra CLIENT=demo-app
```
*   Packages `infrastructure/clients/demo-app`.
*   Pushes to `zot/cd/clients/demo-app`.
*   Configures Flux to reconcile this client.
