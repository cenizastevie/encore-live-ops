FROM hashicorp/terraform:1.17.2 AS terraform
FROM ghcr.io/terraform-linters/tflint:v0.53.0 AS tflint

FROM python:3.12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

COPY --from=terraform /bin/terraform /usr/local/bin/terraform
COPY --from=tflint /usr/local/bin/tflint /usr/local/bin/tflint

# checkov is pinned: a new release can add rules and fail commits that passed
# yesterday. Bump deliberately, then rerun the hooks on all files.
RUN pip install --no-cache-dir pre-commit checkov==3.4.14 ruff mypy pytest

# Non-root user; pre-commit's cache lives in a path we can mount a volume over.
RUN useradd --create-home hooks \
    && mkdir -p /home/hooks/.cache/pre-commit \
    && chown -R hooks:hooks /home/hooks
USER hooks
ENV PRE_COMMIT_HOME=/home/hooks/.cache/pre-commit
# Keep tflint plugins inside the cached volume so `tflint --init` downloads the
# AWS ruleset once, not on every `docker run --rm`.
ENV TFLINT_PLUGIN_DIR=/home/hooks/.cache/pre-commit/tflint-plugins

# The repo is bind-mounted from the host, owned by a different user.
RUN git config --global --add safe.directory '*' \
    && git config --global core.autocrlf true \
    && git config --global core.fileMode false

# autocrlf=true would also turn the LF shell scripts in pre-commit's cloned hook
# repos into CRLF, which bash cannot run. Force LF for *.sh in every repo, plus
# pre-commit-terraform's extensionless lib_getopt, which its hooks source.
RUN printf '*.sh text eol=lf\nlib_getopt text eol=lf\n' > /home/hooks/.gitattributes \
    && git config --global core.attributesFile /home/hooks/.gitattributes

WORKDIR /repo
ENTRYPOINT ["pre-commit"]
