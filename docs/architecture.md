# Architecture

## Components

| Plane | What lives there | Role |
|---|---|---|
| Developer workstation | VS Code + GitLab extension, GitLab Web IDE, SSH client | Writes code and pipeline changes |
| Control plane: **GitLab.com** | Repository, protected default branch, CI orchestration, container registry, OIDC issuer, job artifacts | Source of truth and pipeline orchestrator |
| Execution plane: **Azure VM** | GitLab Runner (Docker executor) with two runners, Docker, egress guard | Runs every job, treated as untrusted |
| External supply-chain services | Docker Hub, ghcr.io, quay.io, Trivy vulnerability DB, npm registry, Semgrep rules, Sigstore | Tool images, vulnerability data, signing |

The runners **poll** GitLab for jobs over outbound HTTPS. The VM needs no inbound port for CI. Its only inbound rule is SSH from the administrator's IP.

## Trust zones

| Zone | Trust | Main threat |
|---|---|---|
| Developer workstation | Trusted | Stolen SSH key or GitLab session |
| GitLab.com | Trusted (SaaS) | Weak account security, unprotected branches |
| Runner VM | **Untrusted by design** | Container breakout, secret theft, data exfiltration |
| Supply-chain services | Partially trusted | Poisoned tool image or package |

Design rule: **assume anything running on a runner may be hostile, and limit what it can reach.**

## Runner VM

| | `sandbox` | `builder` |
|---|---|---|
| Jobs | Untagged: scans, canary, DAST, signing | Tag `builder`: image build |
| Protected branches only | No | Yes |
| Privileged | No | No |
| Capabilities dropped | NET_RAW, MKNOD, SYS_CHROOT, AUDIT_WRITE, SETFCAP | none |
| Security options | `no-new-privileges` | seccomp + AppArmor unconfined (rootless BuildKit) |
| Pull policy | always | always |
| Network | one isolated network per job | one isolated network per job |
| Memory / parallel jobs | 6 GB / 2 | 6 GB / 1 |

Host-level controls:

- **Egress guard** ([runner/ci-egress.sh](../runner/ci-egress.sh)): an iptables chain hooked into `DOCKER-USER` drops container traffic to the Azure metadata service (169.254.169.254) and WireServer (168.63.129.16), while keeping DNS.
- **Network security group:** inbound SSH from the administrator's IP only; no other inbound traffic.
- **Auto-shutdown** every night to limit exposure and cost.
- **Swap** (4 GB) so image builds don't crash the VM.

## Pipeline flow

```mermaid
flowchart LR
    subgraph prepare
        canary[sandbox-canary]
        lock[lockfile]
    end
    subgraph scan
        gl[gitleaks]
        sg[semgrep]
        sca[trivy fs + SBOM]
        hl[hadolint]
        iac[trivy config]
    end
    lock --> sca
    build[build-image<br/>rootless BuildKit] --> img[image-scan-trivy]
    build --> zap[dast-zap]
    img --> sign[sign-image<br/>cosign keyless]
    zap --> sign
```

- **Merge requests** run the canary, the lockfile job and the source scans.
- **The default branch** (and manual runs) also build the image, scan it, attack it with ZAP and sign it.
- Everything after the build refers to the image **by digest** (`image@sha256:…`), never by a mutable tag.

## Gate policy

- **Observe mode** (default): every scanner reports and nothing blocks.
- **Enforce mode** (`ENFORCE_GATES=true`): scanner findings above the threshold fail the job.
- **SAST uses a baseline:** on merge requests, Semgrep compares against the MR's base commit and only *new* findings block. Existing findings are reported on the default branch but never block it. This is the "don't make it worse" policy.
- **`sandbox-canary` always blocks.** If the sandbox leaks, no other result can be trusted.
