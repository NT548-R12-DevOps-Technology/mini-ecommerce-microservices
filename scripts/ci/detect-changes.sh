#!/usr/bin/env bash
set -euo pipefail

IMAGE_TAG="${GITHUB_SHA:0:7}"
echo "image_tag=${IMAGE_TAG}" >> "$GITHUB_OUTPUT"

if [ "${EVENT_NAME:-}" = "workflow_dispatch" ] || [ "${REF_NAME:-}" = "dev" ] || [ "${BASE_REF:-}" = "dev" ]; then
  echo "is_dev_ci=true" >> "$GITHUB_OUTPUT"
else
  echo "is_dev_ci=false" >> "$GITHUB_OUTPUT"
fi

# Detect changed files by event type; CI workflow/script changes or force_all trigger all 6 services.
if [ "${FORCE_ALL:-false}" = "true" ]; then
  CHANGED_FILES=""
  IS_CI_CHANGE="true"
else
  if [ "${EVENT_NAME:-}" = "pull_request" ]; then
    git fetch --no-tags --depth=100 origin "+refs/heads/${BASE_REF}:refs/remotes/origin/${BASE_REF}" || true
    CHANGED_FILES="$(git diff --name-only "origin/${BASE_REF}...HEAD" || true)"
  elif [ -n "${BEFORE_SHA:-}" ] && [ "$BEFORE_SHA" != "0000000000000000000000000000000000000000" ]; then
    CHANGED_FILES="$(git diff --name-only "${BEFORE_SHA}" "${GITHUB_SHA}" || true)"
  else
    CHANGED_FILES=""
  fi

  if [ -z "$CHANGED_FILES" ]; then
    CHANGED_FILES="$(git show --pretty='' --name-only HEAD || true)"
  fi

  IS_CI_CHANGE="false"
  while IFS= read -r file; do
    [ -z "$file" ] && continue
    case "$file" in
      .github/workflows/ci.yml|\
      .github/workflows/service-build.yml|\
      .github/workflows/service-snyk.yml|\
      .github/workflows/service-sonar.yml|\
      .github/workflows/service-trivy.yml|\
      .github/workflows/service-push.yml|\
      scripts/ci/*)
        IS_CI_CHANGE="true"
        break
        ;;
    esac
  done <<< "$CHANGED_FILES"
fi

echo "Changed files:"
echo "$CHANGED_FILES" | sed 's/^/ - /'

export CHANGED_FILES IS_CI_CHANGE FORCE_ALL
python3 - <<'PY'
import json, os

MATRIX = [
    {"name": "api-gateway",     "dir": "api-gateway",     "image": "api-gateway",     "type": "maven", "manifest": "pom.xml"},
    {"name": "user-service",    "dir": "user-service",    "image": "user-service",    "type": "go",    "manifest": "go.mod"},
    {"name": "product-service", "dir": "product-service", "image": "product-service", "type": "maven", "manifest": "pom.xml"},
    {"name": "payment-service", "dir": "payment-service", "image": "payment-service", "type": "maven", "manifest": "pom.xml"},
    {"name": "order-service",   "dir": "order-service",   "image": "order-service",   "type": "maven", "manifest": "pom.xml"},
    {"name": "frontend",        "dir": "front-end",       "image": "frontend",        "type": "node",  "manifest": "package.json"},
]

changed = [line.strip() for line in os.environ.get("CHANGED_FILES", "").splitlines() if line.strip()]
force_all = os.environ.get("IS_CI_CHANGE") == "true" or os.environ.get("FORCE_ALL") == "true"

if force_all:
    selected = MATRIX
    build_contracts = True
else:
    selected = [svc for svc in MATRIX if any(f.startswith(f"{svc['dir']}/") for f in changed)]
    build_contracts = any(f.startswith("api-contracts/") for f in changed)

print("================= CHANGE SUMMARY =================")
print(f"CI config changed  : {os.environ.get('IS_CI_CHANGE')}")
selected_names = {s["name"] for s in selected}
for svc in MATRIX:
    print(f"{svc['name']:<18} : {'true' if svc['name'] in selected_names else 'false'}")
print(f"contracts          : {'true' if build_contracts else 'false'}")
print("==================================================")

with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as fh:
    fh.write(f"services={json.dumps(selected)}\n")
    fh.write(f"any_service={'true' if selected else 'false'}\n")
    fh.write(f"build_contracts={'true' if build_contracts else 'false'}\n")
PY
