#!/bin/bash
# (15.7) Runs the BigWigs packager with a .pkgmeta that may list optional add-ons (the core lists the four packs,
# Gold lists Planner). CurseForge refuses an upload that names a project still waiting on its review ("Invalid
# slug in project relations: 'fantasy-glass-ui-planner' ..."): that link is dropped and the upload tried again,
# so a pack in review never stops a release, and its link comes back by itself once CurseForge approves it.
# Usage: package.sh <path to release.sh> <.pkgmeta> [packager arguments...]
packager="$1"; meta="$2"; shift 2
work=$(mktemp -d)
cp "$meta" "$work/pkgmeta"
dropped=""
for attempt in 1 2 3 4 5 6; do
  log="$work/log$attempt"
  bash "$packager" -m "$work/pkgmeta" "$@" 2>&1 | tee "$log"
  code=${PIPESTATUS[0]}
  bad=$(grep -oE "Invalid slug in project relations: (\\\\*u0027|')[a-z0-9-]+" "$log" | head -1 | sed -E "s/.*(u0027|')//")
  if [ -z "$bad" ] || ! grep -qE "^ *- *$bad *$" "$work/pkgmeta"; then
    [ -n "$dropped" ] && { echo "### Links left out for now (projects in CurseForge review):$dropped" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"; echo "::notice::Optional links left out while in review:$dropped"; }
    exit $code
  fi
  echo "::notice::CurseForge has not approved $bad yet: uploading again without that link"
  dropped="$dropped $bad"
  sed -i -E "/^ *- *$bad *$/d" "$work/pkgmeta"
  # an optional-dependencies list left empty is dropped with its heading
  python3 - "$work/pkgmeta" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r'(?m)^optional-dependencies:\n(?!\s+- )', '', s)
open(p, 'w').write(s)
PY
done
exit 1
