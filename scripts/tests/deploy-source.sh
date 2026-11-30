#!/usr/bin/env bash
set -e
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
unset SUDO_USER
source "$(dirname "$0")/../deploy-updates.sh"
LOG_FILE="$tmp/log"; REPO_DIR="$tmp/working"
git init -q -b main "$tmp/upstream"
commit() { git -C "$1" -c user.name=fixture -c user.email=fixture@example.invalid commit -q --allow-empty -m "$2"; }
commit "$tmp/upstream" initial
git clone -q "$tmp/upstream" "$REPO_DIR"
commit "$tmp/upstream" second
(git_pull); [[ $(git -C "$REPO_DIR" rev-parse HEAD) == $(git -C "$tmp/upstream" rev-parse HEAD) ]]
commit "$REPO_DIR" local; commit "$tmp/upstream" remote
before=$(git -C "$REPO_DIR" rev-parse HEAD)
if (git_pull); then exit 1; fi
[[ $(git -C "$REPO_DIR" rev-parse HEAD) == "$before" ]]
(OCR_UPDATE_SOURCE=local; git() { exit 99; }; git_pull)
printf 'OK: fast-forward, divergent history rejection, explicit offline mode\n'
