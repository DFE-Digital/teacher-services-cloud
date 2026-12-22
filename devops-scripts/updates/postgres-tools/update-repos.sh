#!/usr/bin/env bash
# Copies postgresql-*.yml workflow templates into each repo's .github/workflows folder,
# replaces the postgres-tools stub block in each repo's Makefile, then commits and
# pushes the changes on the given branch.
# Usage: update-repos.sh -b <branch> -m <commit message> [-s] [-p]
# With -p, create/update an open PR using pull-request.md and an existing DevOps label.
# The branch is created from the latest default branch of origin if it does not already
# exist. With -s, all commits on the branch since the default branch are squashed into
# one commit (using the commit message) and the branch is force-pushed (with lease).
# Repos are listed in repos.csv (header: repo,test_env) next to this script and resolved as sibling
# folders of this repository, or under BASE_DIR if set.
# Prints changed (successfully pushed), unchanged and failed repos at the end.
# Continues after repository failures and exits nonzero if any repo failed.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="${SCRIPT_DIR}/../../templates/workflows"
REPOS_FILE="${SCRIPT_DIR}/repos.csv"
PR_FILE="${SCRIPT_DIR}/pull-request.md"
STUB_FILE="${SCRIPT_DIR}/../../makefiles/tsc-tools-stub.tpl"
STUB_START="# start tsc-tools-stub.tpl"
STUB_END="# end tsc-tools-stub.tpl"
BASE_DIR="${BASE_DIR:-$(cd "${SCRIPT_DIR}/../../../.." && pwd)}"
# Change this directory to save reports elsewhere.
REPORT_DIR="${SCRIPT_DIR}/reports"

usage() {
  echo "Usage: $0 -b <branch> -m <commit message> [-s] [-p]" >&2
  exit 1
}

BRANCH=""
MESSAGE=""
SQUASH=0
CREATE_PR=0
while getopts "b:m:sp" opt; do
  case "${opt}" in
    b) BRANCH="${OPTARG}" ;;
    m) MESSAGE="${OPTARG}" ;;
    s) SQUASH=1 ;;
    p) CREATE_PR=1 ;;
    *) usage ;;
  esac
done

[[ -n "${BRANCH}" && -n "${MESSAGE}" ]] || usage
[[ -f "${STUB_FILE}" ]] || { echo "ERROR: ${STUB_FILE} not found" >&2; exit 1; }
[[ -f "${REPOS_FILE}" ]] || { echo "ERROR: ${REPOS_FILE} not found" >&2; exit 1; }
if [[ "${CREATE_PR}" -eq 1 ]]; then
  command -v gh > /dev/null || { echo "ERROR: gh is required for -p" >&2; exit 1; }
  [[ -f "${PR_FILE}" ]] || { echo "ERROR: ${PR_FILE} not found" >&2; exit 1; }
  PR_TITLE="$(head -n 1 "${PR_FILE}")"
  PR_TITLE="${PR_TITLE%$'\r'}"
  [[ "${PR_TITLE}" =~ [^[:space:]] ]] || { echo "ERROR: ${PR_FILE} must start with a PR title" >&2; exit 1; }
  PR_BODY="$(tail -n +2 "${PR_FILE}")"
fi

shopt -s nullglob
templates=("${TEMPLATES_DIR}"/postgresql-*.yml)
if [[ ${#templates[@]} -eq 0 ]]; then
  echo "ERROR: no postgresql-*.yml files found in ${TEMPLATES_DIR}" >&2
  exit 1
fi
mkdir -p "${REPORT_DIR}"
REPORT_FILE="$(mktemp "${REPORT_DIR}/update-repos-$(date +%Y-%m-%d_%H-%M-%S)-XXXXXX.txt")"

# Replaces the block between the stub start/end delimiters with the contents of the stub
# file, which itself contains the delimiters. The delimiters are the start line with the
# ruler line directly above it and the end line with the ruler line directly below it;
# no other lines are removed. If neither delimiter is present the block is appended.
update_makefile() {
  local makefile="$1" tmp has_start=0 has_end=0 start_line end_line

  grep -qxF "${STUB_START}" "${makefile}" && has_start=1
  grep -qxF "${STUB_END}" "${makefile}" && has_end=1

  if [[ ${has_start} -eq 0 && ${has_end} -eq 0 ]]; then
    if [[ -s "${makefile}" ]]; then
      [[ -z "$(tail -c1 "${makefile}")" ]] || printf '\n' >> "${makefile}"
      printf '\n' >> "${makefile}"
    fi
    cat "${STUB_FILE}" >> "${makefile}"
    echo "Appended postgres-tools stub to ${makefile}"
    return 0
  fi

  if [[ ${has_start} -eq 0 || ${has_end} -eq 0 ]]; then
    echo "WARNING: only one stub delimiter found in ${makefile}, Makefile not updated" >&2
    return 1
  fi

  start_line="$(grep -nxF "${STUB_START}" "${makefile}" | head -1 | cut -d: -f1)"
  end_line="$(grep -nxF "${STUB_END}" "${makefile}" | head -1 | cut -d: -f1)"
  if [[ ${end_line} -le ${start_line} ]]; then
    echo "WARNING: stub end delimiter precedes start in ${makefile}, Makefile not updated" >&2
    return 1
  fi

  tmp="$(mktemp)"
  awk -v start="${STUB_START}" -v end="${STUB_END}" -v stub="${STUB_FILE}" '
    BEGIN { getline ruler < stub; close(stub) }
    function flush_prev() { if (have_prev) print prev; have_prev = 0 }
    check_ruler { check_ruler = 0; if ($0 == ruler) next }
    in_block {
      if ($0 == end) { in_block = 0; check_ruler = 1 }
      next
    }
    $0 == start && !done {
      if (have_prev && prev != ruler) print prev
      have_prev = 0
      while ((getline line < stub) > 0) print line
      close(stub)
      in_block = 1; done = 1
      next
    }
    { flush_prev(); prev = $0; have_prev = 1 }
    END { flush_prev() }
  ' "${makefile}" > "${tmp}"

  cat "${tmp}" > "${makefile}"
  rm -f "${tmp}"
}

update_pull_request() (
  cd "${repo_dir}"
  label="$(gh label list --limit 1000 --json name --jq '[.[] | select(.name | ascii_downcase == "devops")][0].name // empty')"
  if [[ -z "${label}" ]]; then
    echo "ERROR: no existing devops label (case-insensitive) found for ${repo}" >&2
    exit 1
  fi
  # REST API is used because gh pr edit/create query the deprecated Projects (classic) GraphQL field
  slug="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"
  owner="${slug%%/*}"
  pr_number="$(gh api -X GET "repos/${slug}/pulls" -f state=open -f head="${owner}:${BRANCH}" --jq '.[0].number // empty')"
  if [[ -n "${pr_number}" ]]; then
    gh api -X PATCH "repos/${slug}/pulls/${pr_number}" \
      -f title="${PR_TITLE}" -f body="${PR_BODY}" --silent
  else
    pr_number="$(gh api -X POST "repos/${slug}/pulls" \
      -f head="${BRANCH}" -f base="${default_branch}" \
      -f title="${PR_TITLE}" -f body="${PR_BODY}" --jq .number)"
  fi
  gh api -X POST "repos/${slug}/issues/${pr_number}/labels" -f "labels[]=${label}" --silent
  echo "Pull request: https://github.com/${slug}/pull/${pr_number}"
)

update_repo() (
  set -e
  repo="$1"
  repo_dir="${BASE_DIR}/${repo}"
  if [[ ! -d "${repo_dir}/.git" ]]; then
    echo "ERROR: ${repo_dir} is not a git repository" >&2
    exit 1
  fi

  echo "==> ${repo}"

  default_branch="$(git -C "${repo_dir}" ls-remote --symref origin HEAD | awk '/^ref:/ { sub("refs/heads/", "", $2); print $2; exit }')"
  if [[ -z "${default_branch}" ]]; then
    echo "ERROR: could not determine default branch of ${repo}" >&2
    exit 1
  fi
  git -C "${repo_dir}" fetch origin

  current="$(git -C "${repo_dir}" rev-parse --abbrev-ref HEAD)"
  if [[ "${current}" != "${BRANCH}" ]]; then
    if git -C "${repo_dir}" show-ref --verify --quiet "refs/heads/${BRANCH}"; then
      git -C "${repo_dir}" checkout "${BRANCH}"
    elif git -C "${repo_dir}" show-ref --verify --quiet "refs/remotes/origin/${BRANCH}"; then
      git -C "${repo_dir}" checkout -b "${BRANCH}" --track "origin/${BRANCH}"
    else
      git -C "${repo_dir}" checkout -b "${BRANCH}" --no-track "origin/${default_branch}"
    fi
  fi

  target="${repo_dir}/.github/workflows"
  mkdir -p "${target}"
  cp -v "${templates[@]}" "${target}/"

  git -C "${repo_dir}" add -- ".github/workflows/postgresql-*.yml"

  makefile=""
  for candidate in makefile Makefile; do
    if [[ -f "${repo_dir}/${candidate}" ]]; then
      makefile="${repo_dir}/${candidate}"
      break
    fi
  done
  if [[ -z "${makefile}" ]]; then
    echo "WARNING: no Makefile found in ${repo_dir}" >&2
  else
    update_makefile "${makefile}"
    git -C "${repo_dir}" add -- "${makefile}"
  fi

  committed=0
  if ! git -C "${repo_dir}" diff --cached --quiet; then
    git -C "${repo_dir}" commit -m "${MESSAGE}"
    committed=1
  fi

  squashed=0
  if [[ "${SQUASH}" -eq 1 ]]; then
    base="$(git -C "${repo_dir}" merge-base HEAD "origin/${default_branch}")"
    if [[ "$(git -C "${repo_dir}" rev-list --count "${base}..HEAD")" -gt 1 ]]; then
      git -C "${repo_dir}" reset --soft "${base}"
      git -C "${repo_dir}" commit -m "${MESSAGE}"
      squashed=1
    fi
  fi

  if [[ ${committed} -eq 0 && ${squashed} -eq 0 ]]; then
    echo "No changes to commit"
    if [[ "${CREATE_PR}" -eq 1 ]]; then
      git -C "${repo_dir}" push -u origin "${BRANCH}"
      update_pull_request
    fi
    exit 10
  fi

  if [[ ${squashed} -eq 1 ]]; then
    # History was rewritten, so the remote branch (if any) needs a forced update
    git -C "${repo_dir}" push --force-with-lease -u origin "${BRANCH}"
  else
    git -C "${repo_dir}" push -u origin "${BRANCH}"
  fi
  if [[ "${CREATE_PR}" -eq 1 ]]; then
    update_pull_request
  fi
)

changed=()
unchanged=()
failed=()

# "|| [[ -n ${repo} ]]" handles a final line without a trailing newline
while IFS=, read -r repo test_env || [[ -n "${repo}" ]]; do
  repo="${repo//[$'\r ']/}"
  test_env="${test_env%$'\r'}"
  [[ -n "${repo}" ]] || continue
  [[ "${repo}" == repo && "${test_env}" == test_env ]] && continue

  # Do not call update_repo in a conditional: that disables Bash errexit inside it.
  set +e
  update_repo "${repo}" < /dev/null
  status=$?
  set -e
  case "${status}" in
    0) changed+=("${repo}") ;;
    10) unchanged+=("${repo}") ;;
    *)
      echo "ERROR: ${repo} failed (exit ${status}); continuing" >&2
      failed+=("${repo}")
      ;;
  esac
done < "${REPOS_FILE}"

{
  printf '\nRepository update report\n'
  printf 'Changed (pushed): %d\n' "${#changed[@]}"
  for repo in "${changed[@]}"; do printf '  %s\n' "${repo}"; done
  printf 'Unchanged: %d\n' "${#unchanged[@]}"
  for repo in "${unchanged[@]}"; do printf '  %s\n' "${repo}"; done
  printf 'Failed: %d\n' "${#failed[@]}"
  for repo in "${failed[@]}"; do printf '  %s\n' "${repo}"; done
} | tee "${REPORT_FILE}"
printf 'Report saved to: %s\n' "${REPORT_FILE}"

[[ ${#failed[@]} -eq 0 ]]
