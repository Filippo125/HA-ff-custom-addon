FROM python:3.12-slim-bookworm AS build

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git \
    && rm -rf /var/lib/apt/lists/*

# The Supervisor builds from this repository alone. Recreate and verify the
# exact fork tree without a second checkout or a published image.
WORKDIR /src
RUN git init -q \
    && git fetch --depth=1 https://github.com/icloud-photos-downloader/icloud_photos_downloader.git \
        01c5beeee5d428dca5bccab2353a7d2226b52988 \
    && git checkout --detach FETCH_HEAD
COPY icloudpd-fork.patch /tmp/icloudpd-fork.patch
RUN git apply --unidiff-zero --index /tmp/icloudpd-fork.patch \
    && test "$(git write-tree)" = 3ef7c51b47cb345a3d2e3c7959bfdad6578ee580 \
    && python -m venv /opt/icloudpd \
    && /opt/icloudpd/bin/pip install --no-cache-dir .

FROM python:3.12-slim-bookworm
LABEL io.hass.type="addon" \
      io.hass.version="1.35.1" \
      io.hass.arch="aarch64|amd64" \
      org.opencontainers.image.source="https://github.com/Filippo125/icloud_photos_downloader" \
      org.opencontainers.image.revision="7999f812cae88990baa266cb5f12f3df0921072e"

RUN apt-get update \
    && apt-get install -y --no-install-recommends jq nginx tzdata \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /opt/icloudpd /opt/icloudpd
COPY init.sh nginx.conf /opt/ha-icloudpd/
RUN nginx -t -c /opt/ha-icloudpd/nginx.conf
ENV PATH="/opt/icloudpd/bin:$PATH"
EXPOSE 8099
ENTRYPOINT ["/bin/sh", "/opt/ha-icloudpd/init.sh"]
