#!/usr/bin/env bash
# (15.0, idea 183) A new minor version goes out as a beta for three days before the full release.
#   beta-first.sh <version> [dir] [now]      (dir defaults to the current folder; now is a Unix time, for the tests)
# For a release X.Y.0 there must be a tag X.Y.0-beta.N in dir's repository made at least three days before now.
# A patch release (X.Y.1 and on) needs none: it fixes a release that already had its beta.
# Prints what it found and exits 0, or prints what is missing and exits 1. The release workflow skips this check
# for a commit that says [no-beta] (an urgent fix to a minor version that cannot wait three days).
set -eu

version="${1:-}"
dir="${2:-.}"
now="${3:-$(date +%s)}"
DAYS=3
if ! echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then echo "not a release version: $version"; exit 1; fi
case "$version" in
  *.0) ;;
  *) echo "$version is a patch release: no beta needed"; exit 0 ;;
esac
oldest=""
oldest_tag=""
while read -r tag when; do
  [ -n "$tag" ] || continue
  echo "$tag" | grep -Eq "^${version//./\\.}-beta\.[0-9]+$" || continue
  if [ -z "$oldest" ] || [ "$when" -lt "$oldest" ]; then oldest="$when"; oldest_tag="$tag"; fi
done < <(git -C "$dir" for-each-ref --format='%(refname:short) %(creatordate:unix)' "refs/tags/${version}-beta.*")
if [ -z "$oldest" ]; then
  echo "no beta of $version yet: cut $version-beta.1 with [beta] first, and release $version three days later"
  exit 1
fi
age=$(( (now - oldest) / 86400 ))
days="days"; [ "$age" -eq 1 ] && days="day"
if [ $(( now - oldest )) -lt $(( DAYS * 86400 )) ]; then
  echo "$oldest_tag is only $age $days old: a minor version stays in beta for $DAYS days"
  exit 1
fi
echo "$oldest_tag has been out for $age $days"
