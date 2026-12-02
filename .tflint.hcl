# tflint config shared by every Terraform directory in the repo.
# The pre-commit hook passes it with --config=__GIT_WORKING_DIR__/.tflint.hcl.

# The built-in `terraform` ruleset (unused declarations, deprecated syntax, ...)
# is enabled by default. Declared here only to make the intent explicit.
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# AWS-aware rules: invalid instance types, deprecated arguments, bad IAM refs.
# Pinned so a new ruleset release can't change what passes. `tflint --init`
# (run by the hook) downloads it from GitHub releases.
plugin "aws" {
  enabled = true
  version = "0.50.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}
