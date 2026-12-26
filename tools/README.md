# tools/

Helper scripts that run dev tooling inside Docker containers, so the host only
needs Docker (and `kind` for the Helm wrapper). Nothing here is part of the
deployed system.

Shell scripts must stay LF (enforced by [`.gitattributes`](../.gitattributes)).

## hooks/ — containerized pre-commit

Runs the repo's pre-commit checks (Terraform fmt/validate/tflint/checkov, ruff,
mypy, and pytest on push) in a container instead of on the host.

| File | Purpose |
|---|---|
| `Dockerfile` | Image with pre-commit, Terraform, tflint, checkov, ruff, mypy, pytest. |
| `run-hooks.sh <pre-commit\|pre-push>` | Builds the `encore-hooks` image if missing, then runs the hooks against the repo. Caches hook environments in the `encore-precommit-cache` volume. |
| `install-hooks.sh` | Writes `.git/hooks/pre-commit` and `pre-push` that call `run-hooks.sh`. Run once per clone. |

- Needs Docker Desktop running. If it is off, commits fail rather than skip the hooks.
- Hook definitions live in [`.pre-commit-config.yaml`](../.pre-commit-config.yaml).

## helm/ — containerized Helm

`helm/helm.sh` runs Helm in a pinned `alpine/helm` image against the local `kind`
cluster. It exists because Windows Application Control blocks a native `helm.exe`.

```sh
tools/helm/helm.sh version --short
tools/helm/helm.sh list -A
```

How it works:

- Image is pinned by version and digest. Keep the Helm version in sync with staging.
- It generates an internal kubeconfig (`kind get kubeconfig --internal`) on every
  run and passes it to the container as an environment variable. It is never
  written to the host or the repo.
- The container joins the `kind` Docker network so it can reach the control plane.
- The current directory is mounted at `/work`, so relative paths to values files
  and charts resolve from where you run it.

Requirements and limits:

- The `kind` cluster must exist and be running (`kind get clusters`). The cluster
  name defaults to `encore`; override with `KIND_CLUSTER`.
- stdin is not forwarded, so `-f -` is unsupported. Pass a real file.
