# DevSecOps CI/CD Lab

> **Status: project in progress.**

A hands-on lab that builds a **secure CI/CD pipeline** and hardens **the pipeline itself**: the runners, credentials, network access and build artifacts.

The application under test is [OWASP Juice Shop](https://github.com/juice-shop/juice-shop), an intentionally vulnerable web app. Its source is not included here; this repository holds only the pipeline, the runner infrastructure and the documentation.

## Why this project

Most DevSecOps examples add scanners to a pipeline and stop there. Real attacks increasingly target the pipeline itself: in March 2026 a backdoored release of a popular security scanner stole CI secrets from the pipelines that ran it ([CVE-2026-33634](https://github.com/aquasecurity/trivy/security/advisories/GHSA-69fq-xp46-6x23)). This lab covers both halves:

- **Security in the pipeline:** secret detection, SAST, SCA with SBOM, IaC and Dockerfile checks, image scanning, DAST, and image signing.
- **Security of the pipeline:** self-hosted runners treated as untrusted sandboxes, with no privileged containers, no Docker socket, dropped capabilities, isolated per-job networks, blocked cloud metadata endpoints, and a canary job that proves these controls hold on every run.

The controls are mapped to the [OWASP Top 10 CI/CD Security Risks](https://owasp.org/www-project-top-10-ci-cd-security-risks/).

## Architecture

```mermaid
flowchart LR
    dev["Developer<br/>VS Code / Web IDE"] -->|git push / MR| gl["GitLab.com<br/>repo · CI · registry · OIDC"]
    gl <-->|runners poll for jobs<br/>outbound HTTPS only| vm
    subgraph vm["Azure VM - self-hosted runners"]
        sb["sandbox runner<br/>scans · canary · DAST · sign"]
        bd["builder runner<br/>rootless image build<br/>protected branches only"]
        eg["egress guard<br/>cloud metadata blocked"]
    end
    vm -->|pull tool images, vuln DBs| ext["Registries · Trivy DB · npm"]
    vm -->|keyless signing| sig["Sigstore<br/>Fulcio + Rekor"]
```

More detail: [docs/architecture.md](docs/architecture.md)

## Pipeline

| Stage | Job | Tool |
|---|---|---|
| prepare | `sandbox-canary` | Proves the runner sandbox holds (metadata blocked, no Docker socket, no secrets) |
| prepare | `lockfile` | npm (generates lockfiles without running install scripts) |
| scan | `secrets-gitleaks` | Gitleaks |
| scan | `sast-semgrep` | Semgrep (only new findings block merge requests) |
| scan | `sca-trivy` | Trivy + CycloneDX SBOM |
| scan | `dockerfile-hadolint` | Hadolint |
| scan | `iac-trivy-config` | Trivy config |
| build | `build-image` | Rootless BuildKit (no privileged mode) |
| image-scan | `image-scan-trivy` | Trivy image + image SBOM |
| dast | `dast-zap` | OWASP ZAP baseline against the running app |
| sign | `sign-image` | Cosign keyless signing, SBOM attestation, verification |

Gates run in **observe mode** by default: every finding is reported and nothing blocks. Setting `ENFORCE_GATES=true` turns them into blocking checks.

Pipeline definition: [pipeline/.gitlab-ci.yml](pipeline/.gitlab-ci.yml)

## Repository layout

```
pipeline/   GitLab CI pipeline
runner/     Runner VM bootstrap (cloud-init), egress guard, runner registration
docs/       Architecture, OWASP CI/CD mapping, accepted risks, results
```

## Documentation

- [Architecture](docs/architecture.md)
- [OWASP Top 10 CI/CD risk mapping](docs/owasp-cicd-mapping.md)
- [Accepted risks](docs/accepted-risks.md)
- [Results](docs/results.md)

## Tech stack

GitLab CI · GitLab Runner (Docker executor) · Docker · Azure · cloud-init · iptables · Gitleaks · Semgrep · Trivy · Hadolint · BuildKit · OWASP ZAP · Cosign / Sigstore · CycloneDX

## License

[MIT](LICENSE)
