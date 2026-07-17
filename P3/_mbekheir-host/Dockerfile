FROM alpine:latest

COPY scripts/configure_host.sh /usr/local/bin/configure_host.sh

RUN apk update && apk add --no-cache bash udev \
		&& chmod +x /usr/local/bin/configure_host.sh

ENTRYPOINT ["/usr/local/bin/configure_host.sh"]