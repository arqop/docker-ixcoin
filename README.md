# ARQOP iXcoin image

Packages the upstream IXCoin v0.14.1 Linux x86_64 daemon and CLI binaries. The image verifies the release archive and the Berkeley DB compatibility package, and carries the legacy Boost, OpenSSL, miniupnpc and libevent ABIs required by the daemon. It does not compile IXCoin source.

- Upstream: <https://github.com/IXCore/IXCoin>
- ARQOP source fork: <https://github.com/arqop/IXCoin>
- Image: `ghcr.io/arqop/ixcoin:v0.14.1`
- Mainnet P2P: TCP 8337; RPC TCP 8338 remains on container loopback and is not published
- Data and home: `/home/ixcoin/.ixcoin`, UID/GID 10001

Build and smoke-check on Elias:

```sh
docker build --platform linux/amd64 -t ghcr.io/arqop/ixcoin:v0.14.1 .
docker run --rm ghcr.io/arqop/ixcoin:v0.14.1 -version
```

Push tag `v0.14.1` to run the GitHub Actions smoke check and publish the versioned image and `latest` to GHCR. The sample Compose file publishes only P2P. Copy `ixcoin.conf.example` to `ixcoin.conf`, then create `ixcoin-data` with ownership `10001:10001`. Keep configuration and chain data out of Git.

The Docker files use the MIT license in `LICENSE`; the upstream license is included at `licenses/upstream-COPYING`.
