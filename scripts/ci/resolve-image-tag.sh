#!/usr/bin/env bash
set -euo pipefail

# Walk recent commits (skipping merge commits) to find the latest SHA already pushed to Docker Hub.
FIRST_IMG_SUFFIX="$(printf '%s' "$SVCS" | jq -r '.[0].image')"
FIRST_IMAGE="${HARBOR_REGISTRY}/${PROJECT}/${FIRST_IMG_SUFFIX}"

RESOLVED_TAG=""
for CANDIDATE in $(git log -n 20 --format=%h HEAD); do
  if docker manifest inspect "${FIRST_IMAGE}:${CANDIDATE}" >/dev/null 2>&1; then
    RESOLVED_TAG="${CANDIDATE}"
    break
  fi
done

if [ -z "${RESOLVED_TAG}" ]; then
  echo "::warning::No recent commit tag found on Docker Hub for ${FIRST_IMAGE}; falling back to 'latest'."
  RESOLVED_TAG="latest"
fi

if [ "${GITHUB_REF_NAME}" = "stag" ]; then
  echo "env_name=stag" >> "$GITHUB_OUTPUT"
  echo "kustomization_path=overlays/staging/kustomization.yaml" >> "$GITHUB_OUTPUT"
else
  echo "env_name=prod" >> "$GITHUB_OUTPUT"
  echo "kustomization_path=overlays/prod/kustomization.yaml" >> "$GITHUB_OUTPUT"
fi

echo "image_tag=${RESOLVED_TAG}" >> "$GITHUB_OUTPUT"
echo "Resolved image tag: ${RESOLVED_TAG}"
