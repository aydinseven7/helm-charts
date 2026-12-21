#!/usr/bin/env bash
# Chart release logic shared by the workflows. Subcommands:
#   pr-bump     bump charts changed in a PR whose version isn't above master and the last tag
#   pr-check    fail if a changed chart's version isn't above master and the last tag; lint it
#   release     on master: release every chart whose version or content isn't tagged yet
#   resolve-tag <tag>  print chart_dir/chart_name/version for a tag, checking it matches Chart.yaml
#
# A chart's "content" is everything in its directory except *.md, so README and
# CHANGELOG edits never cause a release on their own.
set -euo pipefail

BOT_NAME="github-actions[bot]"
BOT_EMAIL="41898282+github-actions[bot]@users.noreply.github.com"

log() { echo "$*" >&2; }
err() { echo "::error::$*" >&2; }

# Top-level scalar from a Chart.yaml on stdin, quotes stripped.
field() { sed -nE "/^$1:/{s/^$1:[[:space:]]*[\"']?([^\"'[:space:]#]+).*/\1/p;q;}"; }

# All chart directories in the repo (vendored subcharts excluded).
chart_dirs() { git ls-files -- '*Chart.yaml' | grep -E '(^|/)Chart\.yaml$' | grep -v '/charts/' | xargs -n1 dirname | sort; }

# Nearest directory at or above a path that holds a Chart.yaml in HEAD.
chart_dir_of() {
  local d
  d=$(dirname "$1")
  while [ "$d" != "." ]; do
    git cat-file -e "HEAD:$d/Chart.yaml" 2>/dev/null && { echo "$d"; return; }
    d=$(dirname "$d")
  done
  return 0
}

# Strictly greater, by version sort.
ver_gt() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n1)" = "$1" ]; }

max_ver() { printf '%s\n' "$@" | grep -v '^$' | sort -V | tail -n1 || true; }

latest_tag_ver() { git tag -l "$1/v*" | sed "s|^$1/v||" | sort -V | tail -n1; }

bump_patch() {
  [[ "$1" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || { err "can't patch-bump non X.Y.Z version '$1'"; return 1; }
  echo "${BASH_REMATCH[1]}.${BASH_REMATCH[2]}.$((BASH_REMATCH[3] + 1))"
}

set_version() { sed -i.bak -E "s/^version:.*/version: $2/" "$1/Chart.yaml" && rm "$1/Chart.yaml.bak"; }

lint() {
  local dir=$1
  if grep -qE '^dependencies:[[:space:]]*$' "$dir/Chart.yaml"; then
    helm dependency update "$dir" >/dev/null || { err "$dir: helm dependency update failed"; return 1; }
  fi
  helm lint "$dir" >/dev/null || { helm lint "$dir" >&2 || true; err "$dir: helm lint failed"; return 1; }
  helm template lint "$dir" >/dev/null || { err "$dir: helm template failed"; return 1; }
}

git_identity() { git config user.name "$BOT_NAME"; git config user.email "$BOT_EMAIL"; }

# Charts with content changes between the PR's merge-base and HEAD.
pr_changed_charts() {
  local mb
  mb=$(git merge-base "origin/$BASE_REF" HEAD)
  git diff --name-only "$mb" HEAD -- . ':(exclude,glob)**/*.md' \
    | while IFS= read -r f; do chart_dir_of "$f"; done | sort -u
}

# Version a PR's chart must exceed: master's version and the last tag, whichever is higher.
pr_floor() {
  local dir=$1 name=$2
  max_ver "$(git show "origin/$BASE_REF:$dir/Chart.yaml" 2>/dev/null | field version || true)" "$(latest_tag_ver "$name")"
}

cmd_pr_bump() {
  : "${BASE_REF:?}" "${HEAD_REF:?}"
  git_identity
  local bumped=0 dir name ver floor new
  for dir in $(pr_changed_charts); do
    name=$(field name < "$dir/Chart.yaml")
    ver=$(field version < "$dir/Chart.yaml")
    floor=$(pr_floor "$dir" "$name")
    if [ -z "$floor" ] || ver_gt "$ver" "$floor"; then
      log "$name: $ver is above master/last tag (${floor:-none}), nothing to bump."
      continue
    fi
    new=$(bump_patch "$floor")
    set_version "$dir" "$new"
    git add "$dir/Chart.yaml"
    # One commit per chart keeps git-cliff's per-chart changelog clean.
    git commit -q -m "chore(${name}): bump chart version to ${new}"
    log "$name: $ver -> $new (master/last tag at $floor)"
    bumped=1
  done
  if [ "$bumped" = 1 ]; then git push -q origin "HEAD:${HEAD_REF}"; fi
}

cmd_pr_check() {
  : "${BASE_REF:?}"
  local failed=0 dir name ver floor
  for dir in $(pr_changed_charts); do
    name=$(field name < "$dir/Chart.yaml")
    ver=$(field version < "$dir/Chart.yaml")
    floor=$(pr_floor "$dir" "$name")
    if [ -n "$floor" ] && ! ver_gt "$ver" "$floor"; then
      err "$name: version $ver must be above $floor (master / last tag) since its content changed"
      failed=1
    fi
    if lint "$dir"; then log "$name $ver: checked"; else failed=1; fi
  done
  return "$failed"
}

# Renders this release's section, puts it at the top of <dir>/CHANGELOG.md (below
# the header, above older sections) and writes the tag message to $4.
changelog() {
  local dir=$1 name=$2 ver=$3 notes=$4 prev=${5:-} file="$1/CHANGELOG.md" section
  local cliff=(git-cliff --config cliff.toml --include-path "${dir}/**" --tag-pattern "^${name}/v" --tag "v${ver}")
  local range=()
  [ -n "$prev" ] && range=("${name}/v${prev}..HEAD")
  section=$("${cliff[@]}" --strip header ${range[@]+"${range[@]}"})
  if [ -f "$file" ]; then
    { awk '/^## \[/{exit} {print}' "$file"; printf '%s\n\n' "$section"; awk 'f || /^## \[/ {f=1; print}' "$file"; } > "$file.new"
    mv "$file.new" "$file"
  else
    printf '%s\n' "$("${cliff[@]}" ${range[@]+"${range[@]}"})" > "$file"
  fi
  # Tag message: "<chart> v<version>", then the section without its own heading.
  { printf '%s v%s\n\n' "$name" "$ver"; printf '%s\n' "$section" | sed '1{/^## /d;}' | sed '/./,$!d'; } > "$notes"
  git add "$file"
  # --cached, so a newly created (untracked) CHANGELOG.md counts as a change.
  if ! git diff --cached --quiet; then git commit -q -m "chore(${name}): update changelog for v${ver}"; fi
}

cmd_release() {
  local dry=${DRY_RUN:-0} failed=0 tags=() dir name ver last rel dupes notes
  git_identity
  dupes=$(for dir in $(chart_dirs); do field name < "$dir/Chart.yaml"; done | sort | uniq -d)
  [ -z "$dupes" ] || { err "duplicate chart names: $dupes"; return 1; }

  for dir in $(chart_dirs); do
    name=$(field name < "$dir/Chart.yaml")
    ver=$(field version < "$dir/Chart.yaml")
    [ -n "$name" ] && [ -n "$ver" ] || { err "$dir: can't read name/version from Chart.yaml"; failed=1; continue; }
    last=$(latest_tag_ver "$name")

    if [ -z "$last" ] || ver_gt "$ver" "$last"; then
      rel=$ver
    elif [ "$ver" = "$last" ]; then
      if git diff --quiet "${name}/v${last}" HEAD -- "$dir" ":(exclude,glob)$dir/**/*.md"; then continue; fi
      rel=$(bump_patch "$ver") || { failed=1; continue; }
    else
      err "$name: Chart.yaml version $ver is below its last tag v$last"
      failed=1; continue
    fi

    log "$name: releasing v$rel (last tag: ${last:-none})"
    lint "$dir" || { failed=1; continue; }
    [ "$dry" = 1 ] && { tags+=("${name}/v${rel}"); continue; }

    if [ "$rel" != "$ver" ]; then
      set_version "$dir" "$rel"
      git add "$dir/Chart.yaml"
      git commit -q -m "chore(${name}): bump chart version to ${rel}"
    fi
    notes=$(mktemp)
    changelog "$dir" "$name" "$rel" "$notes" "$last"
    # Annotated, with the changelog section as message. whitespace cleanup keeps
    # the "### Fixed" lines that the default cleanup would drop as comments.
    git tag -a --cleanup=whitespace -F "$notes" "${name}/v${rel}" HEAD
    rm -f "$notes"
    tags+=("${name}/v${rel}")
  done

  if [ "${#tags[@]}" -eq 0 ]; then log "Nothing to release."; return "$failed"; fi
  if [ "$dry" = 1 ]; then log "Would release: ${tags[*]}"; return "$failed"; fi

  # Commits and tags land together or not at all; a rejected push (master moved)
  # just leaves the work to the run for that newer push.
  git push -q --atomic origin HEAD:master "${tags[@]/#/refs/tags/}"
  for t in "${tags[@]}"; do
    log "Dispatching Release Helm Charts for $t"
    gh workflow run "Release Helm Charts" --ref master -f "tag=${t}"
  done
  return "$failed"
}

cmd_resolve_tag() {
  local tag=$1 name ver dirs dir chart_ver
  [[ "$tag" == */v* ]] || { err "tag '$tag' isn't <chart>/v<version>"; return 1; }
  name=${tag%/v*}
  ver=${tag##*/v}
  dirs=$(for d in $(chart_dirs); do [ "$(field name < "$d/Chart.yaml")" = "$name" ] && echo "$d"; done || true)
  [ -n "$dirs" ] || { err "no Chart.yaml with name: $name"; return 1; }
  [ "$(echo "$dirs" | wc -l)" -eq 1 ] || { err "several charts named $name: $dirs"; return 1; }
  dir=$dirs
  chart_ver=$(field version < "$dir/Chart.yaml")
  [ "$chart_ver" = "$ver" ] || { err "$tag points at a commit where $dir/Chart.yaml says version $chart_ver"; return 1; }
  echo "chart_dir=$dir"
  echo "chart_name=$name"
  echo "version=$ver"
}

case "${1:-}" in
  pr-bump) cmd_pr_bump ;;
  pr-check) cmd_pr_check ;;
  release) cmd_release ;;
  resolve-tag) cmd_resolve_tag "${2:?tag}" ;;
  *) echo "usage: $0 pr-bump|pr-check|release|resolve-tag <tag>" >&2; exit 2 ;;
esac
