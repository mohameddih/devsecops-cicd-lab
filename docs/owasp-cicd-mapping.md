# OWASP Top 10 CI/CD Security Risks: mapping

How the lab addresses each risk in the [OWASP Top 10 CI/CD Security Risks](https://owasp.org/www-project-top-10-ci-cd-security-risks/). "Planned" items are not implemented yet.

| Risk | Controls in place | Planned |
|---|---|---|
| **CICD-SEC-1** Insufficient flow control mechanisms | Protected default branch; build, scan and signing run only on the default branch; protected `builder` runner | Enforce mode with merge-request-only changes |
| **CICD-SEC-2** Inadequate identity and access management | 2FA on the GitLab account; SSH key-only access to the runner VM, from one IP | — |
| **CICD-SEC-3** Dependency chain abuse | Tool images pinned to explicit versions; known-malicious scanner versions avoided; lockfiles generated without install scripts | Digest pinning, internal image mirror, signature verification of tool images |
| **CICD-SEC-4** Poisoned pipeline execution | Merge request pipelines get no secrets; the build runner only accepts protected branches | Review requirement for CI configuration changes |
| **CICD-SEC-5** Insufficient pipeline-based access controls | Separate runners per trust level; per-job networks | Short-lived secrets through OIDC if the pipeline ever needs them |
| **CICD-SEC-6** Insufficient credential hygiene | Gitleaks in CI; runner tokens never stored in scripts, chats or cloud-init; keyless signing (no signing key to leak) | Gitleaks pre-commit hook on this repository |
| **CICD-SEC-7** Insecure system configuration | No privileged containers; no Docker socket; capabilities dropped; `no-new-privileges`; pull policy `always`; job cleanup; inbound SSH restricted | Drop more capabilities as jobs allow |
| **CICD-SEC-8** Ungoverned usage of third-party services | Cloud metadata endpoints blocked for jobs | Domain allowlist proxy for all job egress |
| **CICD-SEC-9** Improper artifact integrity validation | Image handled by digest; Cosign keyless signature; CycloneDX SBOM attestation; signature verified in the pipeline | Signature verification at deployment (admission control) |
| **CICD-SEC-10** Insufficient logging and visibility | Job logs and scanner reports kept as artifacts; canary log on every run | Central findings dashboard; runtime monitoring |
