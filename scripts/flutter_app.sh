#!/usr/bin/env bash
# Run from an app directory. Build the binary and its profile label together.
set -euo pipefail
version=$(awk '$1 == "version:" {print $2; exit}' pubspec.yaml)
if [[ ! $version =~ ^([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)$ ]]; then
  echo "Expected version: major.minor.patch+number in the app pubspec." >&2
  exit 1
fi
name=${BASH_REMATCH[1]}
base=${BASH_REMATCH[2]}
revision=$(git rev-parse --short=10 HEAD)
if [[ -z ${BUILD_NUMBER:-} && $(git rev-parse --is-shallow-repository) == true ]]; then
  echo "Fetch full Git history or supply BUILD_NUMBER in CI." >&2
  exit 1
fi
number=${BUILD_NUMBER:-$((base + $(git rev-list --count HEAD)))}
if [[ ! $number =~ ^[1-9][0-9]*$ ]] || ((number > 2100000000)); then
  echo "Invalid Android build number: $number" >&2
  exit 1
fi
flags=("--dart-define=APP_VERSION_NAME=$name" "--dart-define=APP_BUILD_NUMBER=$number" "--dart-define=APP_GIT_REVISION=$revision")
if [[ ${PWD##*/} == deeksha && -f .env ]]; then
  flags+=("--dart-define-from-file=.env")
fi
if [[ $1 == build ]]; then
  flags+=("--build-name=$name" "--build-number=$number")
fi
if [[ -n ${FLUTTER_BIN:-} ]]; then
  exec "$FLUTTER_BIN" "$@" "${flags[@]}"
fi
exec fvm flutter "$@" "${flags[@]}"
