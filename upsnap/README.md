# UpSnap Helm Chart

A Helm chart for deploying [UpSnap](https://github.com/seriousm4x/UpSnap), a Wake-on-LAN dashboard, on Kubernetes.

## TL;DR

```bash
helm install my-release oci://ghcr.io/aydinseven7/upsnap \
  --set nodeSelector."kubernetes\.io/hostname"=mynode
```

## Introduction

This chart bootstraps an UpSnap deployment on a [Kubernetes](https://kubernetes.io) cluster using the [Helm](https://helm.sh) package manager.

UpSnap requires **host networking**: Wake-on-LAN magic packets are layer-2 broadcasts that never leave a pod network, and the nmap network scan needs ARP on the LAN to find MAC addresses. Pin the pod to a node on the same LAN as the devices to wake via `nodeSelector`.

On first visit, UpSnap asks you to create the admin account. Its data (a PocketBase SQLite database) lives in `/app/pb_data`.

## Prerequisites

- Kubernetes 1.23+
- Helm 3.8.0+
- PV provisioner support in the underlying infrastructure
- A free host port on the node (`port`, default `8090`)

## Installing the Chart

To install the chart with the release name `my-release`:

```bash
helm install my-release oci://ghcr.io/aydinseven7/upsnap
```

## Uninstalling the Chart

To uninstall/delete the `my-release` deployment:

```bash
helm uninstall my-release
```

> **Note:** PersistentVolumeClaims created by the chart are **not** deleted automatically. To remove them:
> ```bash
> kubectl delete pvc my-release-pvc
> ```

## Parameters

### Image parameters

| Name               | Description              | Value                       |
|--------------------|--------------------------|-----------------------------|
| `image.repository` | UpSnap image repository  | `ghcr.io/seriousm4x/upsnap` |
| `image.tag`        | UpSnap image tag (`""` defaults to the chart's `appVersion`) | `""` |
| `image.digest`     | Image digest (`""` with an empty tag uses the chart's `imageDigest` annotation; `""` with a tag pulls by tag only) | `""` |

### UpSnap parameters

| Name                  | Description                                                              | Value      |
|-----------------------|--------------------------------------------------------------------------|------------|
| `port`                | Port UpSnap listens on (`UPSNAP_HTTP_LISTEN=0.0.0.0:<port>`)             | `8090`     |
| `timezone`            | Container timezone, used for cron schedules (`TZ`)                       | `""`       |
| `logLevel`            | Log verbosity (`DEBUG`, `INFO`, `WARN`, `ERROR`, `OFF`)                  | `INFO`     |
| `interval`            | Cron expression (with seconds) for how often devices are pinged          | `""`       |
| `scanRange`           | Network range for device discovery with nmap                             | `""`       |
| `scanTimeout`         | nmap `--host-timeout` for the network scan                               | `""`       |
| `pingPrivileged`      | Use raw ICMP sockets for ping (needs `NET_RAW`)                          | `true`     |
| `websiteTitle`        | Custom website title                                                     | `""`       |
| `extraEnv`            | Extra environment variables for the UpSnap container                     | `[]`       |
| `annotations`         | Pod-level annotations                                                    | `{}`       |
| `replicaCount`        | Number of replicas                                                       | `1`        |
| `updateStrategy.type` | Deployment update strategy                                               | `Recreate` |

### Security parameters

| Name              | Description                                           | Value |
|-------------------|-------------------------------------------------------|-------|
| `securityContext` | Container securityContext (drops ALL, adds `NET_RAW`) | see `values.yaml` |

### ServiceAccount parameters

| Name                         | Description                                                    | Value  |
|------------------------------|----------------------------------------------------------------|--------|
| `serviceAccount.create`      | Create a ServiceAccount for UpSnap                             | `true` |
| `serviceAccount.name`        | ServiceAccount name (defaults to the release name)             | `""`   |
| `serviceAccount.annotations` | Annotations for the ServiceAccount                             | `{}`   |

### Network parameters

| Name          | Description                                            | Value                     |
|---------------|--------------------------------------------------------|---------------------------|
| `hostNetwork` | Enable host networking (required for Wake-on-LAN)      | `true`                    |
| `dnsPolicy`   | DNS policy to use when host networking is enabled      | `ClusterFirstWithHostNet` |

### Persistence parameters

| Name                        | Description                                                     | Value           |
|-----------------------------|-----------------------------------------------------------------|-----------------|
| `persistence.enabled`       | Enable a PersistentVolumeClaim for `/app/pb_data`               | `true`          |
| `persistence.existingClaim` | Use an existing PersistentVolumeClaim instead of creating one   | `""`            |
| `persistence.storageClass`  | StorageClass for the data PVC (`""` uses the cluster default)   | `""`            |
| `persistence.accessMode`    | PVC access mode                                                 | `ReadWriteOnce` |
| `persistence.size`          | Size of the data PVC                                            | `1Gi`           |

### Service parameters

| Name           | Description             | Value       |
|----------------|-------------------------|-------------|
| `service.type` | Kubernetes Service type | `ClusterIP` |
| `service.port` | Service port            | `80`        |

### HTTPRoute parameters

| Name                    | Description                                      | Value   |
|-------------------------|--------------------------------------------------|---------|
| `httpRoute.enabled`     | Create a Gateway API HTTPRoute for the dashboard | `false` |
| `httpRoute.parentRefs`  | Gateway API parentRefs pointing at your Gateway  | `[]`    |
| `httpRoute.host`        | Hostname to route to this service                | `""`    |
| `httpRoute.path`        | Path prefix to match                             | `/`     |
| `httpRoute.annotations` | Annotations for the HTTPRoute                    | `{}`    |

### Scheduling parameters

| Name           | Description                    | Value |
|----------------|--------------------------------|-------|
| `nodeSelector` | Node labels for pod assignment | `{}`  |
| `tolerations`  | Tolerations for pod assignment | `[]`  |
| `affinity`     | Affinity rules for pod assignment | `{}` |

### Resource parameters

| Name        | Description                                            | Value |
|-------------|--------------------------------------------------------|-------|
| `resources` | Resource requests and limits for the UpSnap container  | `{}`  |

## Configuration and installation details

### Ping privileges

With `pingPrivileged: true` (the default), UpSnap pings with raw ICMP sockets, which needs the `NET_RAW` capability the default `securityContext` adds. The image runs as root. Running it as a non-root user with `allowPrivilegeEscalation: false` drops the binary's file capability, so privileged ping and the nmap scan stop working. For unprivileged ping, set `pingPrivileged: false` and make sure the node's `net.ipv4.ping_group_range` includes the container's group.

### Shutdown commands

UpSnap can run shell commands (e.g. `sshpass`/`ssh`, `net rpc`) to shut devices down. The image ships those tools; mount any SSH keys they need yourself.
