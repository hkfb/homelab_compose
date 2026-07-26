# Agent Instructions

## Project Structure

Each service lives in its own subdirectory with a `compose.yaml`. The root `compose.yaml` only contains `include:` directives — no service definitions.

```
homelab_compose/
├── compose.yaml              # Includes all service compose files
├── compose.common.yaml       # Shared network definition
├── example/
│   └── compose.override.yaml # Template for environment-specific config
└── <service>/
    └── compose.yaml          # Service definition
```

## Adding a New Service

1. Create `<service>/compose.yaml` with the service definition
2. Use `restart: unless-stopped`
3. Add Traefik labels (see Traefik section)
4. Add `- ./<service>/compose.yaml` to the root `compose.yaml` (alphabetical order)
5. If the service needs device passthrough, port bindings, or domain-specific config, add it to `example/compose.override.yaml`

## Base Configs vs. Overrides

**Base service configs** (`<service>/compose.yaml`) should be generic and network-agnostic:
- Service image and version
- Restart policy
- Volumes and named volumes
- Traefik labels with bare service names (e.g., `Host(\`servicename\`)`)
- Port labels for Traefik load balancer

**Override configs** (`example/compose.override.yaml`) contain environment-specific settings:
- Static IPs and subnet configuration
- Device passthrough (USB dongles, GPUs, TPUs)
- Domain names in Traefik Host rules (e.g., `Host(\`servicename.homelab.example.com\`)`)
- Bind mounts replacing named volumes
- Port bindings to localhost
- Timezone and locale settings
- Dependency overrides

The override is a template — users copy it to the project root and customize for their environment.

## Network

`compose.common.yaml` defines a shared `homelab` bridge network. All services join this network automatically. Subnet and IP configuration belongs in the override, not the base config.

## Traefik Reverse Proxy

Traefik discovers services via Docker labels. The convention is a two-tier label approach:

**Base configs** use simple hostnames and define the port:
```yaml
labels:
  - "traefik.enable=true"
  - "traefik.http.routers.<service>.rule=Host(`<service>`)"
  - "traefik.http.services.<service>.loadbalancer.server.port=<port>"
```

**Override** replaces the Host rule with a real domain:
```yaml
labels:
  - "traefik.http.routers.<service>.rule=Host(`<service>.homelab.example.com`)"
```

For services defined in remote includes (where base labels can't be added), all Traefik labels go in the override.

## Remote Includes

Some services pull definitions from external Git repos via `include:` with pinned commit SHAs. Do not modify these remote definitions directly — override them in `example/compose.override.yaml`.

## Git Conventions

- **Branches**: lowercase, short, descriptive — named after the service or feature (e.g., `traefik`, `zigbee2mqtt`)
- **Commits**: short, sentence-case, no conventional commit prefix required (e.g., "Add Traefik reverse proxy", "Seed frigate config")
- **No body text** in commit messages — single-line summaries only

## Running

```shell
docker compose up <service> -d
```
