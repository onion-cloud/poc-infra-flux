#!/bin/bash
set -e

# Configuration: Registry Address
REGISTRY="localhost:5000"
REGISTRY_INSECURE="true" # Use --insecure-skip-tls-verify since Zot is HTTP/Self-signed

# Define charts to mirror: "RepoName|RepoURL|ChartName|Version|TargetRepo"
CHARTS=(
    "jetstack|https://charts.jetstack.io|cert-manager|v1.17.0|mirror/charts/jetstack"
    "metrics-server|https://kubernetes-sigs.github.io/metrics-server/|metrics-server|3.12.2|mirror/charts/metrics-server"
    "victoria-metrics|https://victoriametrics.github.io/helm-charts/|victoria-metrics-single|0.10.0|mirror/charts/victoria-metrics"
    "victoria-metrics|https://victoriametrics.github.io/helm-charts/|victoria-logs-single|0.6.0|mirror/charts/victoria-metrics" 
    "open-telemetry|https://open-telemetry.github.io/opentelemetry-helm-charts|opentelemetry-collector|0.80.0|mirror/charts/opentelemetry"
    "spiffe|https://spiffe.github.io/helm-charts-hardened|spire-crds|0.5.0|mirror/charts/spiffe"
    "spiffe|https://spiffe.github.io/helm-charts-hardened|spire|0.28.1|mirror/charts/spiffe"
    "cilium|https://helm.cilium.io/|cilium|1.19.0|mirror/charts/cilium"
    "jetstack|https://charts.jetstack.io|cert-manager-csi-driver-spiffe|v0.11.0|mirror/charts/jetstack"
    "podinfo|https://stefanprodan.github.io/podinfo|podinfo|6.5.4|mirror/charts/podinfo"
)

# Note: victoria-logs is in the same repo as victoria-metrics, so we reuse the repo name/url but target same/different path? 
# Flux HelmRepo url is oci://zot:5000/mirror/charts/victoria-metrics
# If I push multiple charts to same OCI repo, does standard OCI allow that? 
# OCI Helm Repos are usually 1 chart = 1 repo. 
# So I should probably separate them: mirror/charts/victoria-metrics and mirror/charts/victoria-logs?
# BUT my Flux configuration for VictoriaLogs uses `url: oci://zot:5000/mirror/charts/victoria-metrics` AND chart: victoria-logs-single.
# This implies I expect both charts to be in the SAME OCI repo? 
# NO, OCI Helm Repository (Flux) points to the artifact itself usually?
# Wait, Flux `HelmRepository` of type `oci` points to a *repository* that contains charts?
# Actually, for OCI, `url` points to the repository. The `chart` field in `HelmRelease` specifies the *name* of the chart.
# In OCI, the URL is usually `oci://registry/repo`. The chart package is stored there.
# If I start using `oci://localhost:5000/mirror/charts/victoria-metrics`, and I push `victoria-metrics-single` to it, it becomes `oci://localhost:5000/mirror/charts/victoria-metrics/victoria-metrics-single`?
# NO. `helm push` pushes to a registry/repo.
# Example: `helm push mychart-0.1.0.tgz oci://localhost:5000/mycharts`
# Result: `oci://localhost:5000/mycharts/mychart` (tag 0.1.0)
# So if I have two charts, `vm-single` and `vl-single`, and I push both to `oci://localhost:5000/mirror/charts/victoria-metrics`:
# Result: 
#   - `oci://localhost:5000/mirror/charts/victoria-metrics/victoria-metrics-single:0.10.0`
#   - `oci://localhost:5000/mirror/charts/victoria-metrics/victoria-logs-single:0.6.0`
#
# Then Flux `HelmRepository` URL: `oci://zot:5000/mirror/charts/victoria-metrics`
# HelmRelease -> chart: victoria-metrics-single -> Matches!
# HelmRelease -> chart: victoria-logs-single -> Matches!
#
# So YES, I can push multiple named charts to the same "parent" path if Zot/Helm supports the nesting (Registry/Repo/Image).
# Zot supports arbitary nesting. Helm push structure: `oci://<host>/<path>/<chart-name>:<version>`
# So if TargetRepo is `mirror/charts/victoria-metrics`, the final Artifact URL is `oci://localhost:5000/mirror/charts/victoria-metrics/victoria-metrics-single:0.10.0`.
# Flux HelmRepository URL: `oci://zot:5000/mirror/charts/victoria-metrics`.
# Flux OCI Helm repo behavior: "The URL must point to the registry repository where the Helm chart is stored."
# Documentation says: "url: oci://ghcr.io/stefanprodan/charts" -> chart "podinfo" -> expects `ghcr.io/stefanprodan/charts/podinfo`.
# So this structure validates.

echo "🔄 Syncing Helm Charts to OCI Registry (${REGISTRY})..."
helm registry login ${REGISTRY} -u user -p password --insecure 2>/dev/null || echo "⚠️  Login skipped (assuming no auth or insecure)"

for CHART_DEF in "${CHARTS[@]}"; do
    IFS='|' read -r REPO_NAME REPO_URL CHART_NAME VERSION TARGET_PATH <<< "${CHART_DEF}"
    
    echo "--------------------------------------------------------"
    echo "📦 Processing ${CHART_NAME}:${VERSION} from ${REPO_NAME}..."

    # Add Repo
    helm repo add "${REPO_NAME}" "${REPO_URL}" >/dev/null || true
    helm repo update "${REPO_NAME}" >/dev/null

    # Pull Chart
    echo "⬇️  Pulling chart..."
    rm -f "${CHART_NAME}-${VERSION}.tgz" # Clean up previous
    helm pull "${REPO_NAME}/${CHART_NAME}" --version "${VERSION}"

    if [ ! -f "${CHART_NAME}-${VERSION}.tgz" ]; then
        echo "❌ Failed to pull ${CHART_NAME}-${VERSION}.tgz"
        exit 1
    fi

    # Push to OCI
    echo "⬆️  Pushing to oci://${REGISTRY}/${TARGET_PATH}..."
    helm push "${CHART_NAME}-${VERSION}.tgz" "oci://${REGISTRY}/${TARGET_PATH}" --plain-http

    # Cleanup
    rm -f "${CHART_NAME}-${VERSION}.tgz"
    echo "✅ Synced ${CHART_NAME} to ${TARGET_PATH}"
done

echo "🎉 All charts synced successfully!"
