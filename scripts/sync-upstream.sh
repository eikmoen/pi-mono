#!/usr/bin/env bash
set -euo pipefail

CUSTOM_BRANCH="${1:-my-pi}"
UPSTREAM_REMOTE="${UPSTREAM_REMOTE:-upstream}"
ORIGIN_REMOTE="${ORIGIN_REMOTE:-origin}"
MAIN_BRANCH="${MAIN_BRANCH:-main}"

require_clean_worktree() {
  if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "Error: working tree is not clean. Commit or stash your changes first." >&2
    exit 1
  fi
}

require_branch() {
  local branch="$1"
  if ! git show-ref --verify --quiet "refs/heads/${branch}"; then
    echo "Error: local branch '${branch}' does not exist." >&2
    exit 1
  fi
}

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: run this script from inside the git repository." >&2
  exit 1
fi

require_clean_worktree
require_branch "$CUSTOM_BRANCH"

CURRENT_BRANCH="$(git branch --show-current)"

echo "Fetching latest changes from ${UPSTREAM_REMOTE} and ${ORIGIN_REMOTE}..."
git fetch "$UPSTREAM_REMOTE" --prune
git fetch "$ORIGIN_REMOTE" --prune

echo "Syncing ${MAIN_BRANCH} with ${UPSTREAM_REMOTE}/${MAIN_BRANCH}..."
git checkout "$MAIN_BRANCH"
git reset --hard "${UPSTREAM_REMOTE}/${MAIN_BRANCH}"
git push --force-with-lease "$ORIGIN_REMOTE" "$MAIN_BRANCH"

echo "Rebasing ${CUSTOM_BRANCH} onto fresh ${MAIN_BRANCH}..."
git checkout "$CUSTOM_BRANCH"
git rebase "$MAIN_BRANCH"
git push --force-with-lease "$ORIGIN_REMOTE" "$CUSTOM_BRANCH"

if [ "$CURRENT_BRANCH" != "$CUSTOM_BRANCH" ]; then
  git checkout "$CURRENT_BRANCH"
fi

echo
echo "Done."
echo "- ${MAIN_BRANCH} now mirrors ${UPSTREAM_REMOTE}/${MAIN_BRANCH}"
echo "- ${CUSTOM_BRANCH} now contains your changes rebased on top"
