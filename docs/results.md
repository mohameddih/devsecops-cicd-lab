# Results

Latest full pipeline run on the default branch, on self-hosted runners (observe mode).

| Job | Result | Notes |
|---|---|---|
| `sandbox-canary` | ✅ Passed | Cloud metadata and WireServer blocked; no Docker socket; no secrets exposed; DNS works |
| `lockfile` | ✅ Passed | Backend and frontend lockfiles generated (frontend needs `--legacy-peer-deps`) |
| `secrets-gitleaks` | ⚠️ Findings | Expected: the target app contains hard-coded secrets on purpose |
| `sast-semgrep` | ⚠️ Findings | 82 findings on the full scan |
| `sca-trivy` | ⚠️ Findings | Vulnerable npm dependencies (backend and frontend) |
| `dockerfile-hadolint` | ✅ Passed | No error-level issues |
| `iac-trivy-config` | ⚠️ Findings | HIGH/CRITICAL misconfigurations |
| `build-image` | ✅ Passed | Rootless BuildKit, no privileged mode, no Docker socket |
| `image-scan-trivy` | ⚠️ Findings | Vulnerable OS and npm packages in the image |
| `dast-zap` | ✅ Passed | Baseline scan completed; alerts in the HTML report |
| `sign-image` | ✅ Passed | Keyless Cosign signature, SBOM attestation, signature verified |

Total run time: about 9 minutes, with at most two jobs in parallel on a 2 vCPU / 8 GB VM.

⚠️ means the scanner reported findings. In observe mode these are recorded but don't block the pipeline.
