# Commands

Quick reference for running the pre-commit hooks and checking Checkov findings.
Run everything from the repo root (`encore-live-ops/`).

## Pre-commit

> **Hooks run inside Docker.** Windows Application Control blocks the native
> binaries (`pre-commit.exe`, mypy, Checkov's `rustworkx.dll`), so the git
> hooks call `tools/hooks/run-hooks.sh`, which runs pre-commit in the
> `encore-hooks` container. Docker Desktop must be running. On a fresh clone,
> run `sh tools/hooks/install-hooks.sh` once. The commands in the first table
> below won't work natively here; use the Docker versions instead.

| What (Docker) | Command |
|---|---|
| Install the git hooks (once per clone) | `sh tools/hooks/install-hooks.sh` |
| Run commit checks on **staged** files | `sh tools/hooks/run-hooks.sh pre-commit` |
| Run push checks (pytest) | `sh tools/hooks/run-hooks.sh pre-push` |
| Rebuild the image after editing the Dockerfile | `docker build -t encore-hooks tools/hooks` |

| What | Command |
|---|---|
| Run all hooks on **staged** files (same as `git commit`) | `pre-commit run` |
| Run all hooks on **every** file | `pre-commit run --all-files` |
| Run all hooks on one file | `pre-commit run --files bootstrap/main.tf` |
| Run only Checkov | `pre-commit run terraform_checkov --all-files` |
| Run only fmt | `pre-commit run terraform_fmt --all-files` |
| Run only validate | `pre-commit run terraform_validate --all-files` |
| Run only tflint | `pre-commit run terraform_tflint --all-files` |
| Update hook versions in the config | `pre-commit autoupdate` |
| Clear pre-commit's cache | `pre-commit clean` |

> Hooks only check **staged** files unless you pass `--all-files` or `--files`.
> If fmt rewrites a file, `git add` it again before re-running.

## Checkov (run directly, for reading findings)

Running Checkov directly is easier to read than the pre-commit output.

| What | Command |
|---|---|
| Scan the bootstrap folder | `checkov -d bootstrap` |
| Failed checks only, no code snippets | `checkov -d bootstrap --compact --quiet` |
| Check a single rule | `checkov -d bootstrap --check CKV_AWS_21` |
| Save results as JSON | `checkov -d bootstrap -o json > checkov.json` |

Each finding has a `Guide:` link that explains the rule and shows how to fix it.

### Suppressing a check (with a reason)

Put this inline comment inside the resource block:

```hcl
# checkov:skip=CKV_AWS_144:Reason why this check does not apply here
```

## Terraform (inside `bootstrap/`)

| What | Command |
|---|---|
| Download providers | `terraform init` |
| Check config is valid | `terraform validate` |
| Check formatting (no changes) | `terraform fmt -check` |
| Fix formatting | `terraform fmt` |

## Commit

| What | Command |
|---|---|
| Normal commit (runs all hooks) | `git commit -m "message"` |
| Skip only Checkov, once (PowerShell) | `$env:SKIP = "terraform_checkov"; git commit -m "message"; Remove-Item Env:SKIP` |
| Skip only Checkov, once (cmd) | `set SKIP=terraform_checkov && git commit -m "message" && set SKIP=` |

## kind (local Kubernetes)

Cluster is named `encore`, so the kubectl context is `kind-encore`. Docker Desktop
must be running. The cluster does not survive Docker restarts reliably; if it
misbehaves, delete and recreate it from the config.

| What | Command |
|---|---|
| Create the cluster **and** namespaces (idempotent, re-runnable) | `sh kind/setup.sh` |
| Create only the cluster | `kind create cluster --config kind/kind-config.yaml` |
| List clusters | `kind get clusters` |
| Check nodes | `kubectl get nodes --context kind-encore` |
| Delete the cluster | `kind delete cluster --name encore` |

### Namespaces

Created by `kind/setup.sh` (edit its `NAMESPACES` list to add more), so a fresh
cluster gets them automatically.

| What | Command |
|---|---|
| List namespaces | `kubectl get ns --context kind-encore` |
| Create one manually (not tracked in the repo) | `kubectl create namespace <name> --context kind-encore` |

## Helm (via Docker wrapper)

`helm.exe` is blocked by Windows Application Control, so use the wrapper. Anywhere
a doc says `helm ...`, run `sh tools/helm/helm.sh ...`. See `tools/README.md`.

| What | Command |
|---|---|
| Helm version | `sh tools/helm/helm.sh version --short` |
| List releases in all namespaces | `sh tools/helm/helm.sh list -A` |

### Strimzi operator

Installs only the operator (into `strimzi-operator`, watching `kafka` and its own
namespace). It creates no Kafka brokers. Settings are in `kind/strimzi-values.yaml`.
Run from the repo root, after `sh kind/setup.sh`.

Install (needed again after recreating the cluster):

```sh
sh tools/helm/helm.sh install strimzi oci://quay.io/strimzi-helm/strimzi-kafka-operator \
  --version 1.3.1 --namespace strimzi-operator -f kind/strimzi-values.yaml --wait
```

Dry-run (render the manifests without applying them):

```sh
sh tools/helm/helm.sh template strimzi oci://quay.io/strimzi-helm/strimzi-kafka-operator \
  --version 1.3.1 --namespace strimzi-operator -f kind/strimzi-values.yaml
```

| What | Command |
|---|---|
| Check the operator pod | `kubectl get pods -n strimzi-operator --context kind-encore` |
| Check the CRDs | `kubectl get crd --context kind-encore -o name \| grep strimzi` |
| Check RBAC in the watched namespace | `kubectl get rolebinding -n kafka --context kind-encore` |
| Operator logs | `kubectl logs -n strimzi-operator deploy/strimzi-cluster-operator --context kind-encore` |

### ECK operator

Installs only the operator (into `elastic-operator`, managing `elastic`). It
creates no Elasticsearch or Kibana. Settings are in `kind/eck-values.yaml`.
Run from the repo root, after `sh kind/setup.sh`.

Install (needed again after recreating the cluster):

```sh
sh tools/helm/helm.sh install elastic-operator eck-operator \
  --repo https://helm.elastic.co --version 3.5.0 \
  --namespace elastic-operator -f kind/eck-values.yaml --wait
```

Dry-run (render the manifests without applying them):

```sh
sh tools/helm/helm.sh template elastic-operator eck-operator \
  --repo https://helm.elastic.co --version 3.5.0 \
  --namespace elastic-operator -f kind/eck-values.yaml
```

| What | Command |
|---|---|
| Check the operator pod | `kubectl get pods -n elastic-operator --context kind-encore` |
| Check the CRDs | `kubectl get crd --context kind-encore -o name \| grep k8s.elastic.co` |
| Check cluster-wide permissions | `kubectl describe clusterrole elastic-operator --context kind-encore` |
| Operator logs | `kubectl logs -n elastic-operator sts/elastic-operator --context kind-encore` |

## Troubleshooting

| Symptom | Fix |
|---|---|
| `'pre-commit' is not recognized` | Close **all** VS Code windows and reopen (PATH is read at startup). |
| `WSL ... execvpe(/bin/bash) failed` | Same as above: the terminal has an old PATH. Check with `where bash`. `C:\Program Files\Git\bin\bash.exe` must be listed first. |
| tflint hook fails with a Docker error | Start Docker Desktop. tflint runs in a container because Smart App Control blocks the unsigned `tflint.exe`. |
| `tflint` not found in PowerShell/cmd | Expected. It's a bash wrapper (`C:\Users\Steven\bin\tflint`), only usable from hooks or Git Bash. |
