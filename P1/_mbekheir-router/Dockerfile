FROM frrouting/frr:latest

COPY conf/daemons /etc/frr/daemons

RUN apk update \
	&& touch /etc/frr/bgpd.conf /etc/frr/ospfd.conf /etc/frr/isisd.conf

CMD ["/bin/bash", "-c", "/usr/lib/frr/frrinit.sh start && exec /bin/bash"]