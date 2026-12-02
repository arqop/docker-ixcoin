FROM debian:trixie-slim@sha256:a72b4433de1cf7d6bae0c4cee74d0547f58601a643b3375f070c51600d63b6b2 AS debian-base

FROM ubuntu:16.04@sha256:a3785f78ab8547ae2710c89e627783cfa7ee7824d3468cae6835c9f4eae23ff7 AS legacy-libraries
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      libboost-chrono1.58.0 libboost-filesystem1.58.0 libboost-program-options1.58.0 \
      libboost-system1.58.0 libboost-thread1.58.0 libevent-2.0-5 \
      libevent-pthreads-2.0-5 libminiupnpc10 libssl1.0.0 \
 && mkdir /legacy \
 && cp -a /usr/lib/x86_64-linux-gnu/libboost*.so.1.58.0 \
      /usr/lib/x86_64-linux-gnu/libevent*-2.0.so.5* \
      /usr/lib/x86_64-linux-gnu/libminiupnpc.so.10* \
      /lib/x86_64-linux-gnu/libcrypto.so.1.0.0 /legacy/

FROM debian-base AS releases
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp/releases
RUN curl -fsSL --retry 3 -o ixcoin.tar.gz \
      https://github.com/IXCore/IXCoin/releases/download/v0.14.1/ixcoin-0.14.1-x86_64-linux-gnu.tar.gz \
 && curl -fsSL --retry 3 -o libdb.deb \
      'https://archive.debian.org/debian/pool/main/d/db4.8/libdb4.8++_4.8.30-2_amd64.deb' \
 && printf '%s\n' \
      '0b9cc80afa3fa48833004617fc867cd2c9ce8d835f5b462b87243a0138e92231  ixcoin.tar.gz' \
      '07f87fe345c6f6d2e8a5bafe5f8a9d84c5d4b73a58dfc2fe216d0fd7c2c598d2  libdb.deb' \
      | sha256sum -c - \
 && tar -xzf ixcoin.tar.gz ixcoind ixcoin-cli \
 && install -D -m 0755 -t /out/bin ixcoind ixcoin-cli \
 && dpkg-deb -x libdb.deb /tmp/libdb \
 && install -D -m 0644 -t /out/lib /tmp/libdb/usr/lib/libdb_cxx-4.8.so

FROM debian-base
RUN apt-get update \
 && apt-get install -y --no-install-recommends libstdc++6 libzmq5 \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd --gid 10001 ixcoin \
 && useradd --uid 10001 --gid 10001 --create-home --home-dir /home/ixcoin --shell /usr/sbin/nologin ixcoin \
 && mkdir -p /home/ixcoin/.ixcoin \
 && chown -R 10001:10001 /home/ixcoin
COPY --from=legacy-libraries /legacy/ /opt/ixcoin/lib/
COPY --from=releases /out/lib/ /opt/ixcoin/lib/
COPY --from=releases /out/bin/ /usr/local/bin/
COPY licenses/upstream-COPYING /usr/share/doc/ixcoin/upstream-COPYING
ENV HOME=/home/ixcoin LD_LIBRARY_PATH=/opt/ixcoin/lib
WORKDIR /home/ixcoin
COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
USER 10001:10001
VOLUME ["/home/ixcoin/.ixcoin"]
EXPOSE 8337
RUN ixcoind -version | grep -F v0.14.1 && ixcoin-cli -version | grep -F v0.14.1 \
 && ldd /usr/local/bin/ixcoind | tee /tmp/ixcoin-libraries \
 && ! grep -F 'not found' /tmp/ixcoin-libraries \
 && rm /tmp/ixcoin-libraries
HEALTHCHECK --interval=30s --timeout=10s --start-period=2m --retries=3 CMD ixcoin-cli -datadir=/home/ixcoin/.ixcoin -conf=/home/ixcoin/.ixcoin/ixcoin.conf getblockcount >/dev/null || exit 1
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["-datadir=/home/ixcoin/.ixcoin", "-conf=/home/ixcoin/.ixcoin/ixcoin.conf", "-printtoconsole=1"]
