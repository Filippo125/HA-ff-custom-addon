#!/bin/sh
set -eu

addon_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
tag=${TAG:-filippo125/ha-icloudpd-addon:1.35.0}
platform=${PLATFORM:-linux/amd64}

docker buildx build --platform "$platform" --tag "$tag" "$@" "$addon_dir"
