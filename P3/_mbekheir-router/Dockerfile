FROM frrouting/frr:latest

COPY conf/daemons /etc/frr/daemons

COPY scripts/configure_router.sh /usr/local/bin/configure_router.sh

RUN apk update && apk add --no-cache bash udev \
    && chmod +x /usr/local/bin/configure_router.sh \
    && touch /etc/frr/bgpd.conf /etc/frr/ospfd.conf /etc/frr/isisd.conf /etc/frr/frr.conf \
		&& chown frr:frr /etc/frr/bgpd.conf /etc/frr/ospfd.conf /etc/frr/isisd.conf /etc/frr/frr.conf

ENTRYPOINT ["/usr/local/bin/configure_router.sh"]