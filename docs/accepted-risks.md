# Accepted risks

Known limitations of the current setup, stated openly with their mitigation.

| Risk | Why it exists | Mitigation |
|---|---|---|
| `builder` runs with seccomp and AppArmor unconfined | Rootless BuildKit needs them to build images without privileged mode | Runner only accepts jobs from protected branches; separate tag; still no privileged mode or Docker socket |
| Both runners share one VM | Student budget: one VM | A compromise via `builder` requires pushing to a protected branch first |
| `sandbox` drops only selected capabilities, not `ALL` | Some jobs (`apk`, `npm`) need basic capabilities | Remaining capabilities are Docker's restricted default set; tighten job by job |
| Tool images pinned by version tag, not digest | First iteration | Digest pinning and an internal mirror are planned |
| Job egress is open apart from the metadata endpoints | Domain allowlist not built yet | Planned: proxy-based allowlist |
| Gates run in observe mode | The target app is vulnerable on purpose; findings must be triaged first | Enforce mode is one CI/CD variable away |
| Keyless signing writes to a public transparency log | That's how Sigstore keyless signing works | The entry contains the project path and pipeline identity only, no secrets |
| Runner VM has a public IP | Needed for outbound access and SSH administration | Inbound limited to SSH from one IP; key-only authentication; nightly shutdown |
