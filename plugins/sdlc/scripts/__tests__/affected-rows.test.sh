#!/usr/bin/env bash
# affected-rows.test.sh — affected-rows.sh: Nx per package manager, Turborepo, no build tool, and the
# typecheck-target probe, in temp directories.
#   bash plugins/sdlc/scripts/__tests__/affected-rows.test.sh
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
src="$here/../affected-rows.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

pass=0 fail=0
n=0
# check <name> <want, '|' per output line> <setup commands run in a fresh dir>
check() {
  local name="$1" want="$2" dir out
  n=$((n + 1)); dir="$work/r$n"; mkdir -p "$dir"
  (cd "$dir" && eval "$3")
  out="$(cd "$dir" && bash "$src" 2>&1 | tr '\n' '|')"
  if [ "$out" = "$want" ]; then pass=$((pass + 1)); echo "ok   $name"
  else fail=$((fail + 1)); echo "FAIL $name (out '$out', want '$want')"; fi
}

both() { echo "TYPECHECK_AFFECTED=$1 nx affected -t typecheck --base=<BASE_SHA>|TEST_AFFECTED=$1 nx affected -t test --base=<BASE_SHA>|"; }
nx_with_typecheck='echo "{}" > nx.json; mkdir app; echo "{\"targets\":{\"typecheck\":{}}}" > app/project.json'

check "nx + pnpm" "$(both 'pnpm exec')" "$nx_with_typecheck; touch pnpm-lock.yaml"
check "nx + npm" "$(both npx)" "$nx_with_typecheck; touch package-lock.json"
check "nx + yarn" "$(both yarn)" "$nx_with_typecheck; touch yarn.lock"
check "nx + bun (bun.lockb)" "$(both bunx)" "$nx_with_typecheck; touch bun.lockb"
check "nx + bun (bun.lock)" "$(both bunx)" "$nx_with_typecheck; touch bun.lock"
check "nx, no lockfile, packageManager field" "$(both 'pnpm exec')" "$nx_with_typecheck; echo '{\"packageManager\":\"pnpm@9.0.0\"}' > package.json"
check "nx, no lockfile, no field -> npx" "$(both npx)" "$nx_with_typecheck"
check "nx, no typecheck target -> test row only" "TEST_AFFECTED=pnpm exec nx affected -t test --base=<BASE_SHA>|" \
  'echo "{}" > nx.json; touch pnpm-lock.yaml; mkdir app; echo "{}" > app/project.json'
check "nx, typecheck as a package.json script" "$(both yarn)" \
  'echo "{}" > nx.json; touch yarn.lock; mkdir app; echo "{\"scripts\":{\"typecheck\":\"tsc\"}}" > app/package.json'
check "nx, typecheck only under node_modules is ignored" "TEST_AFFECTED=npx nx affected -t test --base=<BASE_SHA>|" \
  'echo "{}" > nx.json; mkdir -p node_modules/x; echo "{\"scripts\":{\"typecheck\":\"tsc\"}}" > node_modules/x/package.json'
check "turborepo + pnpm" "TYPECHECK_AFFECTED=pnpm exec turbo run typecheck --filter='...[<BASE_SHA>]'|TEST_AFFECTED=pnpm exec turbo run test --filter='...[<BASE_SHA>]'|" \
  'echo "{\"tasks\":{\"typecheck\":{}}}" > turbo.json; touch pnpm-lock.yaml'
check "turborepo, no typecheck task -> test row only" "TEST_AFFECTED=npx turbo run test --filter='...[<BASE_SHA>]'|" \
  'echo "{\"tasks\":{\"test\":{}}}" > turbo.json'
check "nx wins over turborepo" "$(both npx)" "$nx_with_typecheck; echo '{}' > turbo.json"
check "no build tool prints nothing" "" 'echo "{}" > package.json; touch pnpm-lock.yaml'
check "empty directory prints nothing" "" ':'

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
