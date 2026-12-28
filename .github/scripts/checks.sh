#!/usr/bin/env bash
# The checks the build doesn't make. Needs nixfmt, actionlint, shellcheck and python3:
#   nix shell --inputs-from . nixpkgs#{nixfmt,actionlint,shellcheck,python3} -c .github/scripts/checks.sh
set -euo pipefail
cd "$(dirname "$0")/../.."

git ls-files -z '*.nix' | xargs -0 nixfmt --check
actionlint
# Not tests/sandbox/scripts: they are sourced by run.sh, not run.
shellcheck packaging/build.sh packaging/smoke.sh .github/scripts/checks.sh tests/sandbox/run.sh
python3 -I .github/scripts/check-links.py
echo "all checks passed"
