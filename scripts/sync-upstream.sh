#!/usr/bin/env bash
set -euo pipefail

UPSTREAM_REMOTE="${1:-upstream}"
ORIGIN_REMOTE="${2:-origin}"
BRANCH="${3:-}"
FORCE_PUSH="${FORCE_PUSH:-false}"
SKIP_CLEAN_CHECK="${SKIP_CLEAN_CHECK:-false}"

ensure_clean_working_tree() {
  if [[ "$SKIP_CLEAN_CHECK" != "true" ]]; then
    if [[ -n "$(git status --porcelain)" ]]; then
      echo "Working tree is not clean. Commit/stash changes or set SKIP_CLEAN_CHECK=true." >&2
      exit 1
    fi
  fi
}

default_branch() {
  if git show-ref --verify --quiet "refs/remotes/${UPSTREAM_REMOTE}/main"; then
    echo "main"; return
  fi
  if git show-ref --verify --quiet "refs/remotes/${UPSTREAM_REMOTE}/master"; then
    echo "master"; return
  fi
  local head
  head=$(git remote show "$UPSTREAM_REMOTE" | awk -F': ' '/HEAD branch/ {print $2}')
  if [[ -n "$head" ]]; then
    echo "$head"; return
  fi
  echo "";
}

ensure_clean_working_tree

echo "Fetching ${UPSTREAM_REMOTE}..."
git fetch "$UPSTREAM_REMOTE"

if [[ -z "$BRANCH" ]]; then
  BRANCH=$(default_branch)
fi
if [[ -z "$BRANCH" ]]; then
  echo "Cannot determine upstream default branch. Pass as 3rd arg." >&2
  exit 1
fi

echo "Rebasing current branch onto ${UPSTREAM_REMOTE}/${BRANCH}..."
git rebase "${UPSTREAM_REMOTE}/${BRANCH}"

if [[ "$FORCE_PUSH" == "true" ]]; then
  echo "Force pushing to ${ORIGIN_REMOTE} ($(git rev-parse --abbrev-ref HEAD))..."
  git push -f "$ORIGIN_REMOTE" HEAD
else
  echo "Rebase done. If you want to update your fork, run:"
  echo "  git push -f ${ORIGIN_REMOTE} HEAD"
fi
