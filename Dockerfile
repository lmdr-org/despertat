# The proxy as a container image. It needs the host's network: magic packets are
# broadcasts, and services listen on the host's ports.
#
#   docker run -d --name despertat --network host --restart unless-stopped \
#     -v ./proxy.yaml:/etc/despertat/proxy.yaml:ro \
#     -v ./agent.token:/etc/despertat/agent.token:ro \
#     -v despertat-state:/var/lib/despertat \
#     ghcr.io/lmdr-org/despertat
FROM --platform=$BUILDPLATFORM golang:1.25-alpine AS build
ARG TARGETOS TARGETARCH TARGETVARIANT VERSION=dev
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
# timetzdata: the awake window follows TZ, and the image has no time zone files.
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH GOARM=${TARGETVARIANT#v} \
    go build -trimpath -tags timetzdata -ldflags "-s -w -X main.version=$VERSION" -o /despertat . \
 && mkdir -p /state

FROM scratch
COPY --from=build /despertat /despertat
COPY --from=build --chown=65534:65534 /state /var/lib/despertat
USER 65534:65534
ENTRYPOINT ["/despertat"]
CMD ["proxy", "-config", "/etc/despertat/proxy.yaml"]
