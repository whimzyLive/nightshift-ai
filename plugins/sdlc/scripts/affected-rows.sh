#!/usr/bin/env bash
set -uo pipefail
# affected-rows.sh — the `Typecheck (affected)` / `Test (affected)` Tooling rows /sdlc:init can pre-fill.
#
# Run at the repo root. Reads the build tool and package manager from files on disk and prints, in order:
#   TYPECHECK_AFFECTED=<command>   only when some project defines a `typecheck` target or script
#   TEST_AFFECTED=<command>
# Prints nothing for a repo whose build tool is not Nx or Turborepo. `<BASE_SHA>` stays literal: the QA
# gate fills it in (refs/qa-gate-runner.md). Nx wins when both nx.json and turbo.json exist.

# Package manager: lockfile precedence of refs/repo-detect.md, then the `packageManager` field.
pm_exec() {
  local pm=""
  if [ -f pnpm-lock.yaml ]; then pm=pnpm
  elif [ -f yarn.lock ]; then pm=yarn
  elif [ -f bun.lockb ] || [ -f bun.lock ]; then pm=bun
  elif [ -f package-lock.json ]; then pm=npm
  elif [ -f package.json ]; then
    pm="$(sed -n 's/.*"packageManager"[[:space:]]*:[[:space:]]*"\([a-z]*\)@.*/\1/p' package.json | head -n 1)"
  fi
  case "$pm" in
    pnpm) echo "pnpm exec" ;;
    yarn) echo "yarn" ;;
    bun) echo "bunx" ;;
    *) echo "npx" ;;
  esac
}

# True when a config or manifest near the root names a `typecheck` target or script.
has_typecheck() {
  local f
  while IFS= read -r f; do
    grep -q '"typecheck"' "$f" 2>/dev/null && return 0
  done < <(find . -maxdepth 4 \( -name node_modules -o -name '.?*' -o -name dist \) -prune -o \
    -type f \( -name nx.json -o -name turbo.json -o -name project.json -o -name package.json \) -print 2>/dev/null)
  return 1
}

if [ -f nx.json ]; then
  px="$(pm_exec)"
  has_typecheck && echo "TYPECHECK_AFFECTED=$px nx affected -t typecheck --base=<BASE_SHA>"
  echo "TEST_AFFECTED=$px nx affected -t test --base=<BASE_SHA>"
elif [ -f turbo.json ]; then
  px="$(pm_exec)"
  has_typecheck && echo "TYPECHECK_AFFECTED=$px turbo run typecheck --filter='...[<BASE_SHA>]'"
  echo "TEST_AFFECTED=$px turbo run test --filter='...[<BASE_SHA>]'"
fi
exit 0
