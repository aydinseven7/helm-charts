# matterjs Helm Chart

A Helm chart for deploying [matter-js/matterjs-server](https://github.com/matter-js/matterjs-server) on Kubernetes.

## TL;DR

```bash
helm install my-release oci://ghcr.io/aydinseven7/matterjs
```

## Introduction

This chart bootstraps a Matter server deployment on a [Kubernetes](https://kubernetes.io) cluster using the [Helm](https://helm.sh) package manager.

The server implements the Matter protocol stack and exposes a WebSocket API and a built-in web dashboard, both on port **5580**, that Home Assistant and browsers use respectively to interact with Matter-compatible smart home devices.

It requires **host networking** and an **unconfined AppArmor profile** so that the Matter transport layers (UDP multicast, Bluetooth) can function correctly. Pin the pod to a node with a Thread or Bluetooth radio via `nodeSelector`.

### Migrating from the `python-matter-server` chart

This chart replaces the `python-matter-server` chart, which already ran matterjs-server from `v1.0.0` on. The values are the same. Resource names come from the release name, so keep your existing release name and the Deployment, Service and PVC (with your fabric and nodes) are reused.

The chart name is part of the Deployment's selector labels, which Kubernetes does not allow to change. Delete the old Deployment once before the first upgrade to this chart; the PVC is not affected:

```bash
kubectl delete deployment my-release
```

## Prerequisites

- Kubernetes 1.23+
- Helm 3.8.0+
- PV provisioner support in the underlying infrastructure
- A node with access to the Thread/BLE radio used for Matter commissioning

## Installing the Chart

To install the chart with the release name `my-release`:

```bash
helm install my-release oci://ghcr.io/aydinseven7/matterjs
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

| Name               | Description                     | Value                                |
|--------------------|----------------------------------|----------------------------------------|
| `image.repository` | Matter server image repository  | `ghcr.io/matter-js/matterjs-server`    |
| `image.tag`        | Matter server image tag (`""` defaults to the chart's `appVersion`) | `""` |
| `image.digest`     | Image digest (`""` with an empty tag uses the chart's `imageDigest` annotation; `""` with a tag pulls by tag only) | `""` |

### Matter Server parameters

| Name             | Description                                                                                            | Value            |
|------------------|-----------------------------------------------------------------------------------------------------------|------------------|
| `logLevel`       | Log verbosity (`silly`, `debug`, `info`, `notice`, `warn`, `error`, `fatal`)                              | `info`           |
| `storagePath`    | Path inside the container where Matter commissioning data is persisted                                   | `/data`          |
| `productionMode` | Set `true` when accessed through a reverse proxy/ingress, so the dashboard connects to the WS server at the current URL instead of prompting for one | `false` |
| `extraEnv`       | Extra environment variables for the container; every matterjs-server CLI option can be set as an env var (see [cli.md](https://github.com/matter-js/matterjs-server/blob/main/docs/cli.md)) | `[]` |
| `fsGroup`        | Group ownership applied to the data PVC on mount (must match the image's runtime uid/gid, `1000`)         | `1000`           |
| `annotations`    | Pod-level annotations (AppArmor confinement disabled by default)                                          | See values.yaml  |
| `replicaCount`   | Number of replicas                                                                                         | `1`              |
| `updateStrategy.type` | Deployment update strategy (`Recreate`: the running pod holds host port 5580 and the RWO volume)      | `Recreate`       |

### ServiceAccount parameters

| Name                         | Description                                                                         | Value  |
|------------------------------|---------------------------------------------------------------------------------------|--------|
| `serviceAccount.create`      | Create a ServiceAccount for the Matter server                                       | `true` |
| `serviceAccount.name`        | ServiceAccount name (defaults to the release name; must already exist when `create` is `false`) | `""` |
| `serviceAccount.annotations` | Annotations for the ServiceAccount                                                  | `{}`   |

### Deployment metadata parameters

| Name                     | Description                                                                    | Value |
|--------------------------|----------------------------------------------------------------------------------|-------|
| `deployment.extraLabels` | Extra labels for the Deployment resource itself                                | `{}`  |
| `deployment.annotations` | Annotations for the Deployment resource itself (not the pod template)          | `{}`  |

### Network parameters

| Name          | Description                                                        | Value                     |
|---------------|--------------------------------------------------------------------|---------------------------|
| `hostNetwork` | Enable host networking (required for Matter UDP multicast)         | `true`                    |
| `dnsPolicy`   | DNS policy to use when host networking is enabled                  | `ClusterFirstWithHostNet` |

### Persistence parameters

| Name                       | Description                                                         | Value           |
|----------------------------|---------------------------------------------------------------------|-----------------|
| `persistence.enabled`      | Enable a PersistentVolumeClaim for Matter commissioning data        | `true`          |
| `persistence.existingClaim`| Use an existing PVC instead of creating one (other `persistence.*` fields below are ignored) | `""` |
| `persistence.storageClass` | StorageClass for the data PVC (`""` uses the cluster default)       | `longhorn`      |
| `persistence.accessMode`   | PVC access mode                                                     | `ReadWriteOnce` |
| `persistence.size`         | Size of the data PVC                                                | `1Gi`           |
| `persistence.extraLabels`  | Extra labels for the PersistentVolumeClaim                          | `{}`            |
| `persistence.annotations`  | Annotations for the PersistentVolumeClaim                           | `{}`            |

### Service parameters

| Name                 | Description                                                                    | Value       |
|----------------------|---------------------------------------------------------------------------------|-------------|
| `service.type`       | Kubernetes Service type                                                        | `ClusterIP` |
| `service.port`       | Matter WebSocket API + built-in dashboard port (used by Home Assistant and for browser access) | `5580` |
| `service.targetPort` | Port the server listens on inside the container                                | `5580`      |
| `service.extraLabels`| Extra labels for the Service                                                   | `{}`        |
| `service.annotations`| Annotations for the Service                                                    | `{}`        |

### HTTPRoute parameters

| Name                        | Description                                                             | Value |
|-----------------------------|--------------------------------------------------------------------------|-------|
| `httpRoute.enabled`         | Create a Gateway API HTTPRoute for the dashboard/WebSocket API           | `false` |
| `httpRoute.parentRefs`      | Gateway API parentRefs pointing at your Gateway                         | `[]`  |
| `httpRoute.host`            | Hostname to route to this service                                       | `""`  |
| `httpRoute.path`            | Path prefix to match                                                    | `/`   |
| `httpRoute.extraLabels`     | Extra labels for the HTTPRoute                                          | `{}`  |
| `httpRoute.annotations`     | Annotations for the HTTPRoute                                           | `{}`  |

### Scheduling parameters

| Name           | Description                     | Value |
|----------------|----------------------------------|-------|
| `nodeSelector` | Node labels for pod assignment  | `{}`  |
| `tolerations`  | Tolerations for pod assignment  | `[]`  |
| `affinity`     | Affinity rules for pod assignment | `{}` |

### Resource parameters

| Name        | Description                                                     | Value |
|-------------|-------------------------------------------------------------------|-------|
| `resources` | Resource requests and limits for the Matter Server container    | `{}`  |

## Configuration and installation details

### Connecting Home Assistant

Point your Home Assistant Matter integration at the WebSocket service. If the release name is `my-release` and both are in the same namespace, the address is:

```
ws://my-release-svc:5580/ws
```

### Accessing the dashboard

The server ships a built-in web dashboard on the same port as the WebSocket API. Browse to `http://my-release-svc:5580` (or the node/host address if using `hostNetwork`). If it's exposed through a reverse proxy or ingress, set `productionMode: true` so the dashboard connects to the WS server automatically instead of prompting for an address.

### Host networking and AppArmor

Matter uses UDP multicast for device discovery and Bluetooth for commissioning. Both require host networking and an unconfined AppArmor profile. These are enabled by default — do not disable them without understanding the impact on device commissioning.

### Exposing via Gateway API (HTTPRoute)

If you're using the [Kubernetes Gateway API](https://gateway-api.sigs.k8s.io/) and want to reach the dashboard/WebSocket API through an existing Gateway instead of `hostNetwork` or a raw Service, set:

```yaml
httpRoute:
  enabled: true
  parentRefs:
    - name: my-gateway
      namespace: gateway
  host: matter-server.example.com
```

This also requires the Gateway API CRDs to be installed in the cluster. Since traffic will no longer arrive at the same URL the dashboard was loaded from, set `productionMode: true` as well (see [Accessing the dashboard](#accessing-the-dashboard)).

### Pinning to a specific node

Use `nodeSelector` to ensure the pod is scheduled on a node with the required Thread or Bluetooth radio:

```yaml
nodeSelector:
  kubernetes.io/hostname: my-node
```
