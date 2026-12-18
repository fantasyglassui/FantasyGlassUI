#!/bin/bash
# (15.6) Builds and uploads each optional pack to its own CurseForge project, after the core.
# Usage: upload-packs.sh <path to BigWigs release.sh> <tag>
# Each pack: .pkgmeta-<pack> (what goes in the zip, "needs Fantasy Glass UI"), project ID in its TOC.
packager="$1"; tag="$2"
failed=""
for pack in planner gold analytics workbench; do
  case $pack in
    planner) name="Planner"; folder=FantasyGlassUI_Planner ;;
    gold) name="Gold"; folder=FantasyGlassUI_Gold ;;
    analytics) name="Analytics"; folder=FantasyGlassUI_Analytics ;;
    workbench) name="Workbench"; folder=FantasyGlassUI_Workbench ;;
  esac
  echo "::group::Fantasy Glass UI $name"
  if ! GITHUB_REF="refs/tags/$tag" GITHUB_REF_NAME="$tag" GITHUB_REF_TYPE=tag \
      bash .github/package.sh "$packager" ".pkgmeta-$pack" -n "Fantasy Glass UI $name {project-version}:$folder-{project-version}"; then
    failed="$failed $name"
  fi
  echo "::endgroup::"
done
if [ -n "$failed" ]; then
  echo "### Optional packs not uploaded:$failed" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
  echo "::warning::Optional packs not uploaded:$failed (the core release is up; rerun or upload these by hand)"
fi
exit 0
