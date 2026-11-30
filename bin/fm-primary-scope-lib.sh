#!/usr/bin/env bash
# Shared marker-or-plain-checkout predicate for tracked hooks that must act only
# in a genuine firstmate primary home.
# This file is sourced by hook entrypoints and has no side effects on source.
# fm_primary_root_matches is split out so a caller can confirm primary-home
# identity before its gitignored state dir exists, such as to create it.

# Return 0 when $1 carries a genuine secondmate-home marker.
fm_root_is_secondmate_home() {
  local marker="$1/.fm-secondmate-home" id LC_ALL=C
  [ -L "$marker" ] && return 1
  [ -f "$marker" ] || return 1
  IFS= read -r id < "$marker" 2>/dev/null || return 1
  id=${id//[[:space:]]/}
  [ -n "$id" ] || return 1
  case "$id" in
    *[!A-Za-z0-9._-]*) return 1 ;;
  esac
  return 0
}

# Return 0 when $1 is a genuine primary root, regardless of whether its state
# dir exists yet. A valid secondmate marker force-includes a linked secondmate
# home. Otherwise only a plain checkout is primary, never a linked task
# worktree.
fm_primary_root_matches() {
  local root=$1 git_dir git_common_dir
  if ! fm_root_is_secondmate_home "$root"; then
    git_dir=$(git -C "$root" rev-parse --git-dir 2>/dev/null) || return 1
    git_common_dir=$(git -C "$root" rev-parse --git-common-dir 2>/dev/null) || return 1
    [ "$git_dir" = "$git_common_dir" ] || return 1
  fi
  [ -f "$root/AGENTS.md" ] || return 1
  [ -d "$root/bin" ] || return 1
}

# Return 0 when $1 is a genuine primary root whose effective state dir $2
# already exists.
fm_primary_scope_matches() {
  local root=$1 state=$2
  fm_primary_root_matches "$root" && [ -d "$state" ]
}

# Print the effective FM_HOME for a primary script or hook running from checkout
# root $1. Honors an explicit FM_HOME pointing to the same checkout or to a
# data-only home directory, but ignores a stale inherited FM_HOME that points to
# a different full Firstmate checkout (one carrying its own AGENTS.md and
# bin/fm-session-start.sh) so launches and hooks cannot silently target another
# fleet.
fm_primary_effective_home() {  # <root> [candidate-home]
  local root=$1 cand=${2:-${FM_HOME:-}} root_real cand_real
  root_real=$(CDPATH='' cd -- "$root" 2>/dev/null && pwd -P) || root_real=$root
  if [ -z "$cand" ]; then
    printf '%s\n' "$root_real"
    return 0
  fi
  cand_real=$(CDPATH='' cd -- "$cand" 2>/dev/null && pwd -P) || cand_real=$cand
  if [ "$cand_real" != "$root_real" ] \
     && [ -f "$cand_real/AGENTS.md" ] \
     && [ -f "$cand_real/bin/fm-session-start.sh" ]; then
    printf '%s\n' "$root_real"
    return 0
  fi
  printf '%s\n' "$cand_real"
}
