# Operational Guides

## 👩‍💻 Developer Workflows

### Adding a New Client
1.  Create a new directory: `infrastructure/clients/<client-name>`.
2.  Add your manifests (HelmRelease, Kustomization, generic YAMLs).
3.  Create a `kustomization.yaml` entry point.
4.  Deploy:
    ```bash
    make client-infra CLIENT=<client-name>
    ```

### Updating Platform Infrastructure
1.  Modify manifests in `infrastructure/platform`.
2.  Push changes:
    ```bash
    make platform-infra
    ```
    *   *Note: script checks for changes and only pushes if content differs.*

## 🔧 Debugging & Troubleshooting

### Zot Connectivity
*   **Check Zot Container**: `docker logs -f zot`
*   **Verify Catalog**: `curl http://localhost:5000/v2/_catalog`

### Flux Reconciliation
*   **List Sources**: `flux get sources oci`
*   **List Kustomizations**: `flux get kustomizations`
*   **Force Reconciliation**: `flux reconcile source oci <name>`

### Image Pull Issues
If a pod fails with `ImagePullBackOff`:
1.  Check the pod events: `kubectl describe pod <pod-name>`
2.  Verify the mirror configuration on a node:
    ```bash
    docker exec -it infra-poc-worker cat /etc/containerd/config.toml
    ```
    Ensure it points to `http://zot:5000/v2/mirror`.
