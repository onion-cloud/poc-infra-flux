# AGENT.md: Cloud-Native Infrastructure Engineer

## 🎯 Mission

Build and maintain a sovereign, resilient, and production-ready Kubernetes platform. The platform must be managed via **GitOps (FluxCD)** using an **OCI-first approach** to ensure autonomy from external Git providers and support near-air-gapped operations.

---

## 🏗️ System Architecture Overview

The platform transitions from a traditional Git-to-Cluster flow to a **CI-to-OCI-to-Cluster** flow.

1. **Source of Truth:** Git (GitLab/GitHub).
2. **Delivery Pivot:** **Zot Registry** (External container hosting OCI Artifacts and acting as a Virtual Registry/Pull-through cache).
3. **Reconciler:** **FluxCD** (consuming OCI repositories).
4. **Local Environment:** **Kind** (with local registry binding).
5. **Target Environment:** Any CNCF-compliant Cloud provider.

---

## 🛠️ Technical Stack

### Core Orchestration

* **Engine:** Kubernetes (Kind for POC, Cloud-agnostic for Prod).
* **GitOps:** FluxCD (OCI Repository mode).
* **Registry:** Zot (OCI Artifacts + Proxy/Cache).

### Administration & Security

* **Secrets Management:** **OpenBao** (Vault fork) + **External Secrets Operator (ESO)**.
* **Identity & PKI:** **Cert-manager** (Self-signed for internal/POC, Let's Encrypt for Prod).
* **Networking:** Strict **NetworkPolicies** (Default deny, label-based isolation).

### Data & Operations

* **Backup:** **Velero** (K8s state) + **Plakar** (Deduplicated data backup).
* **Identity:** **Authentik** (Authentication & Authorization).

### Monitoring (The "VOT" Stack)

* **VictoriaMetrics** (Metrics storage & Operator).
* **VictoriaLogs** (Logs storage & Operator).
* **OpenTelemetry (OTel)** (Traces and collection).
* **Grafana** (Visualization).

### Cloud-Like Services

* **Database:** **CloudNativePG (CNPG)** (Operator-led PostgreSQL).
* **Serverless:** **OpenFaaS**.
* **Object Storage:** **Minio** (Operator-led S3-compatible storage).

---

## 🚀 Operational Workflow

### Phase 1: The Bootstrap (Cercle 0)

1. Provision the Kubernetes cluster.
2. Spin up **Zot** as an external container (Docker Compose).
3. Install **FluxCD** and **Cert-manager** using Zot as the source.
3. Label namespaces: `type: admin`, `type: monitoring`, or `type: client`.

### Phase 2: OCI-GitOps Reconciliation

1. **Package:** Convert `./infrastructure` manifests into OCI artifacts.
2. **Push:** Upload artifacts to Zot.
3. **Sync:** Configure Flux `OCIRepository` to watch Zot and apply changes.

---

## 🔐 Security Constraints

* **Zero Trust:** No cross-namespace communication between `client` and `admin` namespaces unless explicitly allowed.
* **Secret Integrity:** No plain-text secrets in Git. Use ESO to bridge OpenBao and K8s.
* **Immutability:** Once the bootstrap is finished, manual `kubectl` edits are forbidden. Everything must go through the OCI push.

---

## 📋 Definition of Done (DoD)

* [x] Cluster is reachable and Flux is reconciling from Zot.
* [x] Zot is successfully caching external Docker images (offline resilience).
* [ ] OpenBao is initialized and ESO can sync a test secret.
* [x] NetworkPolicies prevent a pod in `client-ns` from curling Zot or OpenBao.
* [ ] CNPG is running with a backup schedule managed by Velero/Plakar.

---

## 🤖 Instructions for the AI Agent

* **Be Modular:** Keep Kustomizations small and focused.
* **Stay Cloud-Ready:** Avoid `hostPath` or specific local-only drivers. Use generic StorageClasses.
* **Documentation:** Every new component must be added to the Flux dependency graph (`dependsOn`) to ensure correct boot order (e.g., Cert-manager before OpenBao).
* **scripts:** Use scripts to automate repetitive tasks and document them.