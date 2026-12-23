#!/usr/bin/env bash
# Runs make <test_env> postgres-tools-action-inputs for each repo in repos.csv.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOS_FILE="${SCRIPT_DIR}/repos.csv"
BASE_DIR="${BASE_DIR:-$(cd "${SCRIPT_DIR}/../../../.." && pwd)}"
# Change this directory to save reports elsewhere.
REPORT_DIR="${SCRIPT_DIR}/reports"

[[ -f "${REPOS_FILE}" ]] || { echo "ERROR: ${REPOS_FILE} not found" >&2; exit 1; }
mkdir -p "${REPORT_DIR}"
REPORT_FILE="$(mktemp "${REPORT_DIR}/test-repos-$(date +%Y-%m-%d_%H-%M-%S)-XXXXXX.txt")"
output="$(mktemp)"
trap 'rm -f "${output}"' EXIT

test_repo() {
  local repo_dir="${BASE_DIR}/$1" test_env="$2"
  if [[ ! -d "${repo_dir}" ]]; then
    echo "ERROR: ${repo_dir} not found" >&2
    return 1
  fi
  if [[ -z "${test_env}" || "${test_env}" == -* || "${test_env}" == *=* ]]; then
    echo "ERROR: missing or invalid test_env for $1" >&2
    return 1
  fi

  if ! (cd "${repo_dir}" && make -s "${test_env}" postgres-tools-action-inputs) > "${output}"; then
    echo "ERROR: make failed for $1 (${test_env})" >&2
    cat "${output}" >&2
    return 1
  fi

  if ! awk -F= '
    BEGIN {
      split("cluster_name cluster_rg namespace storage_account_name deployment_name db_tools_pod_name container_name", keys, " ")
      for (i in keys) expected[keys[i]] = 1
    }
    {
      if (!($1 in expected) || seen[$1]++ || index($0, "=") == 0 ||
          substr($0, index($0, "=") + 1) !~ /[^[:space:]]/) invalid = 1
    }
    END {
      if (NR != 7) invalid = 1
      for (key in expected) if (!(key in seen)) invalid = 1
      exit invalid
    }
  ' "${output}"; then
    echo "ERROR: $1 must return exactly the seven expected key=value lines, each with a non-empty value" >&2
    cat "${output}" >&2
    return 1
  fi
}

passed=()
failed=()
while IFS=, read -r repo test_env || [[ -n "${repo}" ]]; do
  repo="${repo//[$'\r ']/}"
  test_env="${test_env%$'\r'}"
  [[ -n "${repo}" ]] || continue
  [[ "${repo}" == repo && "${test_env}" == test_env ]] && continue

  echo "==> ${repo} (${test_env})"
  if test_repo "${repo}" "${test_env}" < /dev/null; then
    passed+=("${repo}")
  else
    failed+=("${repo}")
  fi
done < "${REPOS_FILE}"

{
  printf '\nRepository test report\n'
  printf 'Passed: %d\n' "${#passed[@]}"
  for repo in "${passed[@]}"; do printf '  %s\n' "${repo}"; done
  printf 'Failed: %d\n' "${#failed[@]}"
  for repo in "${failed[@]}"; do printf '  %s\n' "${repo}"; done
} | tee "${REPORT_FILE}"
printf 'Report saved to: %s\n' "${REPORT_FILE}"
[[ ${#failed[@]} -eq 0 ]]
