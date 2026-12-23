# helm-charts
Public version of some Helm Charts used in my Homelab, where charts were not available. \
Yes, there are some issues such as using Deployments instead of StatefulSets for databases, maybe I'll get to that at a later time

## Charts

### [Dawarich](dawarich/)
Self-hosted location history tracker. Includes a custom chart for the Dawarich Rails app (+ Sidekiq worker) with a bundled CloudNativePG PostGIS cluster and Valkey.

| Chart | Description |
|-------|-------------|
| [`dawarich/dawarich-helm-chart`](dawarich/dawarich-helm-chart/) | Dawarich server + Sidekiq background worker, with a CNPG PostGIS cluster and Valkey |
| [`dawarich/postgis-helm-chart`](dawarich/postgis-helm-chart/) | Legacy plain PostgreSQL 17 + PostGIS Deployment (superseded by the bundled CNPG cluster) |

### [Immich](immich/)
Self-hosted photo and video management. Includes a custom chart for the Immich server (with optional ML sidecar, Valkey, and a bundled CloudNativePG cluster on the Immich-patched PostgreSQL image), a legacy chart for a plain PostgreSQL Deployment, and a standalone ML helper chart for offloading inference to a separate node.

| Chart | Description |
|-------|-------------|
| [`immich/immich-server-helm-chart`](immich/immich-server-helm-chart/) | Immich server + optional ML sidecar, with a CNPG PostgreSQL cluster and Valkey |
| [`immich/database-helm-chart`](immich/database-helm-chart/) | Legacy plain PostgreSQL 14 Deployment (superseded by the bundled CNPG cluster) |
| [`immich/immich-ml-helper-chart`](immich/immich-ml-helper-chart/) | Standalone ML pod for separate node/cluster deployments |

### [AirTrail](airtrail/)
Self-hosted personal flight tracking system. Includes a custom chart for the AirTrail app, with optional CloudNativePG-backed PostgreSQL provisioning.

| Chart | Description |
|-------|-------------|
| [`airtrail`](airtrail/) | AirTrail server, with optional CNPG `Cluster` provisioning |

### [ESPHome](esphome/)
Self-hosted dashboard for building and flashing ESPHome firmware, commonly paired with Home Assistant.

| Chart | Description |
|-------|-------------|
| [`esphome`](esphome/) | ESPHome dashboard |

### [matterjs](matterjs/)
Self-hosted Matter controller server ([matter-js/matterjs-server](https://github.com/matter-js/matterjs-server)), commonly paired with Home Assistant.

| Chart | Description |
|-------|-------------|
| [`matterjs`](matterjs/) | matterjs-server |
| [`python-matter-server/python-matter-server-chart`](python-matter-server/python-matter-server-chart/) | Legacy name of the same chart (superseded by `matterjs`) |

### [paperless-gpt](paperless-gpt/)
LLM-powered OCR/tagging assistant for paperless-ngx.

| Chart | Description |
|-------|-------------|
| [`paperless-gpt`](paperless-gpt/) | paperless-gpt server |

### [UpSnap](upsnap/)
Wake-on-LAN dashboard with device status, network scan and scheduled wake/shutdown.

| Chart | Description |
|-------|-------------|
| [`upsnap`](upsnap/) | UpSnap server |

## Usage

All charts are packaged and published to the GitHub Container Registry as OCI artifacts. No Helm repo add step is needed — install directly with `helm install`:

```bash
helm install <release-name> oci://ghcr.io/aydinseven7/<chart-name> --namespace <namespace>
```

### Available packages

| Chart | OCI reference |
|-------|---------------|
| `dawarich` | `oci://ghcr.io/aydinseven7/dawarich` |
| `postgis` | `oci://ghcr.io/aydinseven7/postgis` |
| `immich` | `oci://ghcr.io/aydinseven7/immich` |
| `immich-database` | `oci://ghcr.io/aydinseven7/immich-database` |
| `immich-ml-helper` | `oci://ghcr.io/aydinseven7/immich-ml-helper` |
| `airtrail` | `oci://ghcr.io/aydinseven7/airtrail` |
| `esphome` | `oci://ghcr.io/aydinseven7/esphome` |
| `matterjs` | `oci://ghcr.io/aydinseven7/matterjs` |
| `python-matter-server` | `oci://ghcr.io/aydinseven7/python-matter-server` |

To pin a specific version, append `--version <chart-version>`:

```bash
helm install dawarich oci://ghcr.io/aydinseven7/dawarich \
  --version 0.1.0 \
  --namespace dawarich
```

To inspect a chart before installing:

```bash
helm show values oci://ghcr.io/aydinseven7/dawarich
helm show readme  oci://ghcr.io/aydinseven7/dawarich
```

## AI Disclaimer

Parts of this repository were assisted by AI (Claude/Github Copilot). The heaviest use was in sanitizing the charts and their documentation — removing personal details, standardizing comments, and writing the READMEs. AI was also used during the initial creation of some charts, though to a lesser extent, with the actual logic and structure largely written by hand.
