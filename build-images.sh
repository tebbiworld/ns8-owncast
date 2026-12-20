#!/bin/bash

#
# Copyright (C) 2026 tebbi
# SPDX-License-Identifier: GPL-3.0-or-later
#

set -e

images=()
repobase="${REPOBASE:-ghcr.io/tebbiworld}"
reponame="owncast"

# Official upstream Owncast image, fully pinned (tag + digest) so Renovate can
# track it and a moving tag can never change what we ship. Exposed to the unit
# as ${OWNCAST_IMAGE} through the org.nethserver.images label. owncast/owncast
# runs its own process as container uid 0 with WorkingDir /app and keeps all
# state under /app/data (the owncast-data volume); it serves the web/admin UI
# on 8080 and the RTMP ingest on 1935.
owncast_image="docker.io/owncast/owncast:0.3.0@sha256:0f35b568b1098d2badbde2dbf3c73a902009c95eb687c647edea04d6da079a78"

runtime_images=(
    "${owncast_image}"
)

container=$(buildah from scratch)

if ! buildah containers --format "{{.ContainerName}}" | grep -q nodebuilder-owncast; then
    echo "Pulling NodeJS runtime..."
    buildah from --name nodebuilder-owncast -v "${PWD}:/usr/src:Z" docker.io/library/node:24.16.0-slim
fi

echo "Build static UI files with node..."
buildah run \
    --workingdir=/usr/src/ui \
    --env="NODE_OPTIONS=--openssl-legacy-provider" \
    nodebuilder-owncast \
    sh -c "yarn install && yarn build"

buildah add "${container}" imageroot /imageroot
buildah add "${container}" ui/dist /ui
# Authorizations:
#   traefik@node:routeadm  the web/admin UI is reverse-proxied (TLS terminated)
#                          by the node Traefik; the admin surface is optionally
#                          bound to an ipAllowList path router.
#   node:fwadm             the RTMP ingest 1935 is opened on the node firewall;
#                          its reach (public / LAN) is the source scope of that
#                          rule.
# tcp-ports-demand=1: one loopback port for the web UI (Traefik upstream).
# max-per-node=1: the RTMP ingest is published on the fixed host port 1935, so
#                 only one instance can run per node.
buildah config --entrypoint=/ \
    --label="org.nethserver.authorizations=traefik@node:routeadm node:fwadm" \
    --label="org.nethserver.tcp-ports-demand=1" \
    --label="org.nethserver.max-per-node=1" \
    --label="org.nethserver.rootfull=0" \
    --label="org.nethserver.images=${runtime_images[*]}" \
    --label="org.nethserver.volumes=owncast-data" \
    "${container}"
buildah commit "${container}" "${repobase}/${reponame}"

images+=("${repobase}/${reponame}")

if [[ -n "${CI}" ]]; then
    printf "images=%s\n" "${images[*],,}" >> "${GITHUB_OUTPUT}"
else
    printf "Publish the images with:\n\n"
    for image in "${images[@],,}"; do printf "  buildah push %s docker://%s:%s\n" "${image}" "${image}" "${IMAGETAG:-latest}" ; done
    printf "\n"
fi
