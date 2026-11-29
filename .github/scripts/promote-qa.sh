#!/usr/bin/env bash
# Writes an image tag into the QA overlays of a todo-gitops checkout and pushes it.
# Meant to run in CI only.
#
# Usage: promote-qa.sh <gitops-checkout-directory> <image-tag>
set -euo pipefail

readonly gitops_directory="${1:?gitops checkout directory is required}"
readonly image_tag="${2:?image tag is required}"
readonly branch="main"
readonly max_attempts=5
readonly overlays=(
  "kustomize/todo-api/overlays/qa"
  "kustomize/todo-ui/overlays/qa"
)

if [[ ! "$image_tag" =~ ^[0-9a-f]{40}$ ]]; then
  echo "Image tag must be a full commit SHA, got: $image_tag" >&2
  exit 1
fi

cd "$gitops_directory"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

for ((attempt = 1; attempt <= max_attempts; attempt++)); do
  # Start from the latest remote state every time, so retrying a rejected push is safe.
  git fetch --quiet origin "$branch"
  git reset --quiet --hard "origin/$branch"

  for overlay in "${overlays[@]}"; do
    file="$overlay/kustomization.yaml"
    matches="$(grep -cE '^[[:space:]]*newTag:' "$file" || true)"
    if [[ "$matches" != "1" ]]; then
      echo "Expected exactly one newTag line in $file, found: ${matches:-0}" >&2
      exit 1
    fi
    sed -i -E "s|^([[:space:]]*newTag:).*|\1 \"$image_tag\"|" "$file"
  done

  if git diff --quiet; then
    echo "QA is already at $image_tag"
    exit 0
  fi

  git commit --quiet --all --message "qa: deploy $image_tag"
  if git push --quiet origin "HEAD:$branch"; then
    echo "QA promoted to $image_tag"
    exit 0
  fi

  echo "Push rejected (attempt $attempt of $max_attempts), retrying" >&2
  sleep "$((attempt * 2))"
done

echo "Could not push to todo-gitops after $max_attempts attempts" >&2
exit 1
