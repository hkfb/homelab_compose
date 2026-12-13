# Forgejo

Forgejo hosts Git repositories and OCI container, npm, PyPI, and other
packages. The service uses SQLite and stores its configuration, database,
repositories, and packages in the `forgejo_data` volume. SSH and public
registration are disabled; Git access uses HTTP(S).
The standard Forgejo image still runs an SSH daemon inside the container, but
no SSH port is published and Forgejo's SSH Git access is disabled. Other
containers on the shared network can reach the daemon.

## Setup

1. Choose a dedicated hostname, such as `forgejo.homelab.example.com`, and
   point it at your existing HTTPS proxy. Configure the proxy to forward the
   entire hostname, including `/v2/`, to Traefik, preserving the host and
   forwarded protocol. Allow enough upload size and time for container images,
   including Traefik's `entryPoints.web.transport.respondingTimeouts.readTimeout`
   as well as any limits and timeouts on the external proxy.
   The checked-in Traefik configuration does not publish a host port or provide
   HTTPS; arrange a reachable ingress path separately. Configure each proxy to
   accept forwarded headers only from its trusted upstream.
2. Set these Compose interpolation variables in the root project `.env` or
   export them in the shell. Replace the example subnet with the actual
   Traefik source IP or network as seen by Forgejo. The default trusts only
   loopback, not Traefik. Do not use `*` or trust an untrusted network.

   ```dotenv
   FORGEJO_DOMAIN=forgejo.homelab.example.com
   FORGEJO_ROOT_URL=https://forgejo.homelab.example.com/
   FORGEJO_TRUSTED_PROXIES=172.25.0.0/24
   ```

   The root URL must match the URL clients use, including any nonstandard port
   and the trailing slash. Set it before installation. These variables configure
   the included service directly; do not define another `forgejo` service in
   the root override, since Compose does not merge conflicts across includes.
3. Restrict access to the installer to administrators before starting the
   service. From the repository root, check the rendered settings and start it:

   ```sh
   docker compose config
   docker compose up -d forgejo
   ```

4. Open the HTTPS URL, complete installation with SQLite, and create the initial
   administrator in the installer. Confirm you can sign in and the installer is
   locked before allowing other clients to connect. Create personal access
   tokens with the necessary permissions for package publishing. A user or
   organization owns each package; repository access alone does not determine
   package access.

The base URL defaults to `http://forgejo/` for consistency with other services,
but HTTP exposes passwords and tokens on the network. Use trusted HTTPS for
clients. If the proxy uses a private CA, install that CA in each client and
container engine's trust store. Configure the proxy chain and Forgejo's
`REVERSE_PROXY_LIMIT` for your network if client IP forwarding is needed.

## Use

Create a repository in the web interface and use its HTTPS clone URL. For
packages, replace the example hostname, owner, and package names below. Use a
personal access token when prompted; do not put tokens in command history or
committed configuration files.

```sh
docker login forgejo.homelab.example.com
docker tag local-image:latest forgejo.homelab.example.com/owner/image:latest
docker push forgejo.homelab.example.com/owner/image:latest
docker pull forgejo.homelab.example.com/owner/image:latest
```

Podman supports the same image naming and `login`, `tag`, `push`, and `pull`
commands. Public packages can be read without authentication when the owner's
visibility permits it; publishing and private package access require credentials.

- [npm registry setup and publishing](https://forgejo.org/docs/v15.0/user/packages/npm/): configure the owner-specific `/api/packages/<owner>/npm/` registry and token, then use `npm publish` and `npm install`.
- [Python registry setup and publishing](https://forgejo.org/docs/v15.0/user/packages/pypi/): upload with Twine to `/api/packages/<owner>/pypi` and install with pip from `/api/packages/<owner>/pypi/simple`.
- [Container registry](https://forgejo.org/docs/v15.0/user/packages/container/) and [package access restrictions](https://forgejo.org/docs/v15.0/user/packages/).

Avoid using pip's `--extra-index-url` with private packages without addressing
dependency confusion. Forgejo is a package host, not a substitute for a
configured upstream package cache.

## Backup and upgrades

The named volume is not a backup. Stop Forgejo and back up the entire volume,
including the SQLite database, repositories, package blobs, configuration, and
generated secrets. Keep an off-host copy and test restoration. Back up before
upgrading, consult the [upgrade guide](https://forgejo.org/docs/v15.0/admin/upgrade/),
and update the pinned image deliberately.
