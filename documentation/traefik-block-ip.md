# Blocking traffic at the Traefik ingress

Traefik can block traffic to **all services in a cluster** from one place. Three middlewares are defined in each `cluster/terraform_kubernetes/config/traefik/<env>.values.yaml` under `extraObjects`. They are not active until one is listed under `ports.websecure.http.middlewares`.

| Scenario | Middleware | Result |
|---|---|---|
| Block everything | `block-all` | every request gets a 403 |
| Block everything except some IPs (e.g. VPN) | `allow-only` | only the listed IPs/CIDRs get through, the rest get a 403 |
| Block one IP or range | `deny-ip` | the listed IPs/CIDRs get a 403, everyone else gets through |

`block-all` and `allow-only` use the built-in Traefik `ipAllowList`. `deny-ip` uses the [kvncrw/denyip](https://github.com/kvncrw/denyip) plugin, because Traefik has no built-in deny list.

## How the client IP is found

Traffic arrives via Azure Front Door, so the connection address is Front Door, not the user. The user's IP is in the `X-Forwarded-For` header, which Front Door appends to.

- `allow-only` uses `ipStrategy.depth: 1`, which reads the **last** `X-Forwarded-For` entry. A client cannot spoof this, because it is the entry added by the proxy in front of Traefik.
- `deny-ip` checks **every** `X-Forwarded-For` entry and the connection address. If any one is denied, the request is blocked.

Verified locally against Traefik v3.7.1 (the version of the current chart): spoofed headers do not get past either middleware.

Not yet verified: exactly what Front Door puts in `X-Forwarded-For`. Before relying on `allow-only` in production, confirm in development that the last entry is the real client IP.

## Switch a block on

1. Edit the values file for each environment you want to block (`development`, `platform-test`, `test`, `production`).
2. Under `ports.websecure.http.middlewares`, uncomment **one** of `block-all`, `allow-only` or `deny-ip`.
3. For `allow-only` or `deny-ip`, replace the placeholder `127.0.0.1` in the matching `extraObjects` entry with the IPs or CIDRs.
4. Raise a PR and merge. `deploy-cluster.yml` applies to platform-test, test, then production in turn.
5. Check: `kubectl -n traefik get middleware`, then `curl -I` a service with a header such as `X-Forwarded-For: <blocked ip>`.
6. In development first, also check the Azure load balancer health probe stays healthy after enabling `block-all` or `allow-only` (the probe path is set in `traefik_ingress.tf`). This has not been verified.

To use more than one at once (e.g. `deny-ip` and `allow-only`), uncomment each one.

## Switch a block off

Comment the line out again and merge. Do not delete the middleware definitions.

## Faster than the pipeline

The pipeline deploys one environment after another. For an emergency in one environment, run the plan and apply by hand with `make <env> terraform-kubernetes-apply` after editing the values file, then raise the PR so main matches the cluster.

## The vendored plugin

The plugin files are in `cluster/terraform_kubernetes/config/traefik/plugins/denyip` (v1.3.0, Apache-2.0), unchanged from the upstream tag. `traefik_ingress.tf` loads them into a ConfigMap and Traefik loads them at start, so nothing is downloaded from GitHub at runtime. A checksum annotation restarts the Traefik pods when the files change. The first apply after this was added also rolled the Traefik pods in every environment (rolling update, see `updateStrategy` in the values files), even with no block enabled.

To upgrade, replace `denyip.go`, `go.mod`, `.traefik.yml` and `LICENSE` with the files from the new upstream tag and update the version in the comment in `traefik_ingress.tf`.

Notes:
- An invalid IP or CIDR in `ipDenyList` makes the middleware fail to build (per the upstream README), so check the values before merging.
- `deny-ip` accepts single IPs and CIDRs (IPv4 and IPv6), not `a-b` ranges.
- Blocked requests get a 403 with an empty body.
