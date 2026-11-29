# Registering the runners

Two runners run on the same VM, one per trust level.

| Runner | Runs | GitLab settings |
|---|---|---|
| `sandbox` | Untagged jobs: scans, canary, DAST, signing | Run untagged jobs ✅ · not protected |
| `builder` | Jobs tagged `builder`: image build | Tag `builder` · run untagged ❌ · **Protected** ✅ |

## 1. Create the runners in GitLab

Project → Settings → CI/CD → Runners:

1. Turn **off** instance (shared) runners for the project, so jobs can only run on this VM.
2. **New project runner** → create `sandbox`, then `builder`, with the settings above. Copy each `glrt-…` authentication token. GitLab shows it only once.

## 2. Register them on the VM

`read -rs` keeps the token off the screen and out of shell history. Never paste tokens into scripts, chats or cloud-init custom data.

**sandbox** (strict):

```bash
read -rs TOKEN && sudo gitlab-runner register --non-interactive \
  --url https://gitlab.com --token "$TOKEN" \
  --name sandbox --limit 2 \
  --executor docker --docker-image alpine:3.22 \
  --docker-privileged=false \
  --docker-cap-drop NET_RAW --docker-cap-drop MKNOD --docker-cap-drop SYS_CHROOT \
  --docker-cap-drop AUDIT_WRITE --docker-cap-drop SETFCAP \
  --docker-security-opt no-new-privileges:true \
  --docker-pull-policy always --docker-allowed-pull-policies always \
  --docker-volumes /cache --docker-memory 6g \
  --env FF_NETWORK_PER_BUILD=true --env FF_ENABLE_JOB_CLEANUP=true \
  && unset TOKEN
```

**builder** (rootless BuildKit needs seccomp and AppArmor unconfined instead of privileged mode; this is an accepted risk, limited by protected-branches-only use):

```bash
read -rs TOKEN && sudo gitlab-runner register --non-interactive \
  --url https://gitlab.com --token "$TOKEN" \
  --name builder --limit 1 \
  --executor docker --docker-image alpine:3.22 \
  --docker-privileged=false \
  --docker-security-opt seccomp:unconfined --docker-security-opt apparmor:unconfined \
  --docker-pull-policy always --docker-allowed-pull-policies always \
  --docker-volumes /cache --docker-memory 6g \
  --env FF_NETWORK_PER_BUILD=true --env FF_ENABLE_JOB_CLEANUP=true \
  && unset TOKEN
```

## 3. Limit concurrency and verify

```bash
sudo sed -i 's/^concurrent = .*/concurrent = 2/' /etc/gitlab-runner/config.toml
sudo gitlab-runner restart && sudo gitlab-runner verify
sudo grep -v -i token /etc/gitlab-runner/config.toml   # review the config without printing tokens
```

`concurrent = 2` keeps an 8 GB VM from running out of memory during image builds.

## What the settings do

| Setting | Purpose |
|---|---|
| `privileged=false`, no `docker.sock` volume | A job cannot take over the Docker host |
| `cap-drop …` | Removes Linux capabilities jobs don't need (raw sockets, device creation…) |
| `no-new-privileges` | Blocks privilege escalation through setuid binaries |
| `pull-policy always` | Never reuses a cached, possibly tampered image |
| `FF_NETWORK_PER_BUILD` | Each job gets its own isolated Docker network |
| `FF_ENABLE_JOB_CLEANUP` | Removes job containers and files after each run |
| Separate protected `builder` | The less-restricted build runner only runs code from protected branches |
