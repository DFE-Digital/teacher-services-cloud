# Blocking traffic at the Traefik ingress

Traefik can block traffic to **all services in a cluster** from one place. Two middlewares are defined in each `cluster/terraform_kubernetes/config/traefik/<env>.values.yaml` under `extraObjects`. They are not active until one is listed under `ports.websecure.http.middlewares`.

| Scenario | Middleware | Result |
|---|---|---|
| Block everything | `block-all` | every request gets a 403 |
| Block one IP or range | `deny-ip` | the listed IPs/CIDRs get a 403, everyone else gets through |

`block-all` uses the built-in Traefik `ipAllowList` with a dummy range. `deny-ip` uses the [kvncrw/denyip](https://github.com/kvncrw/denyip) plugin, because Traefik has no built-in deny list.

**Not included: "block everything except some IPs".** An `ipAllowList` middleware (`allow-only`) was tested and removed, because it can be bypassed (see below). Add it back only after direct access to the Traefik public IP is restricted to Front Door.

## How the client IP is found

Traffic normally arrives via Azure Front Door, so the connection address is Front Door, not the user. The user's IP is in the `X-Forwarded-For` header, which Front Door appends to.

- `deny-ip` checks **every** `X-Forwarded-For` entry and the connection address. If any one is denied, the request is blocked, even if the header is spoofed (test A2).
- `allow-only` (removed) used `ipStrategy.depth: 1`, which reads the **last** `X-Forwarded-For` entry and ignores the connection address, so a request with no header was blocked even from an allowed IP (test B1).

**`allow-only` can be bypassed by a client that reaches Traefik directly.** Traefik trusts `X-Forwarded-For` (`forwardedHeaders.insecure: true`), so a client that skips Front Door can send `X-Forwarded-For: <allowed IP>` and get through (test B6). This applies to production: its Traefik public IP is allowed from `Internet` on all ports by the node resource group NSG, and a direct request to it is answered by Traefik (HTTP 404, checked 2026-12-10). `block-all` and `deny-ip` are not affected.

Not yet verified: exactly what Front Door puts in `X-Forwarded-For`. The tests below ran on `cluster3`, where DNS points straight at Traefik with no Front Door. The B tests are kept as the evidence for removing `allow-only`.

## Test results

Run on dev `cluster3` (Traefik chart 40.2.0, Traefik v3.7.1) against the welcome app, from public IP `208.127.46.239`. Middleware config was changed in `development.values.yaml` and applied with `make development terraform-kubernetes-apply ENVIRONMENT=cluster3`. "Other IP" means a request from a pod inside the cluster.

| # | Middleware (config) | Request | Expected | Result |
|---|---|---|---|---|
| T1 | none | no `X-Forwarded-For` | 200 | 200 pass |
| T2 | none | `X-Forwarded-For: 198.51.100.7` | 200 | 200 pass |
| A1 | `deny-ip` [my IP] | no header (real source = my IP) | 403 | 403 pass |
| A2 | `deny-ip` [my IP] | `X-Forwarded-For: 9.9.9.9` (spoof) | 403 | 403 pass |
| A3 | `deny-ip` [my IP] | `X-Forwarded-For: <my IP>` | 403 | 403 pass |
| A4 | `deny-ip` [my IP] | blocked response body | empty | 0 bytes pass |
| A5 | `deny-ip` [my IP] | other IP | 200 | 200 pass |
| B1 | `allow-only` [my IP] | no header | 403 (see note above) | 403 pass |
| B2 | `allow-only` [my IP] | `X-Forwarded-For: <my IP>` | 200 | 200 pass |
| B3 | `allow-only` [my IP] | `X-Forwarded-For: 9.9.9.9` | 403 | 403 pass |
| B4 | `allow-only` [my IP] | `X-Forwarded-For: <my IP>, 9.9.9.9` | 403 | 403 pass |
| B5 | `allow-only` [my IP] | `X-Forwarded-For: 9.9.9.9, <my IP>` | 200 | 200 pass |
| B6 | `allow-only` [my IP] | other IP, `X-Forwarded-For: <my IP>` | 403 | **200 fail: spoofable, see above** |
| C1 | `block-all` | no header | 403 | 403 pass |
| C2 | `block-all` | `X-Forwarded-For: <my IP>` | 403 | 403 pass |
| C3 | `block-all` | 5 Traefik pods stay Ready, 5 service endpoints | unchanged | unchanged pass |
| C4 | `block-all` | Azure LB probe | not affected | probe is HTTP `:31542/healthz` (kube-proxy health-check node port, `externalTrafficPolicy: Local`), so Traefik middlewares cannot affect it pass |
| D1 | all commented out (default) | no header | 200 | 200 pass |
| D2 | all commented out (default) | `X-Forwarded-For: <my IP>` | 200 | 200 pass |

Also checked on `cluster3`: the `traefik-local-plugin-denyip` ConfigMap exists, Traefik logs `Plugins loaded`, and the three middlewares exist after a normal apply with nothing enabled.

## Switch a block on

1. Edit the values file for each environment you want to block (`development`, `platform-test`, `test`, `production`).
2. Under `ports.websecure.http.middlewares`, uncomment `block-all` or `deny-ip`.
3. For `deny-ip`, replace the placeholder `127.0.0.1` in its `extraObjects` entry with the IPs or CIDRs to block.
4. Raise a PR and merge. `deploy-cluster.yml` applies to platform-test, test, then production in turn.
5. Check: `kubectl -n traefik get middleware`, then `curl -I` a service with a header such as `X-Forwarded-For: <blocked ip>`.

`block-all` makes `deny-ip` redundant, so enable only one of them.

## Switch a block off

Comment the line out again and merge. Do not delete the middleware definitions.

## Faster than the pipeline

The pipeline deploys one environment after another. For an emergency in one environment, run the plan and apply by hand with `make <env> terraform-kubernetes-apply` after editing the values file, then raise the PR so main matches the cluster.

## The vendored plugin

The plugin files are in `cluster/terraform_kubernetes/config/traefik/plugins/denyip` (v1.3.0, Apache-2.0), from the upstream tag with one change: the `require github.com/stretchr/testify` line is removed from `go.mod`. It is only used by upstream's tests, which are not copied here, and the plugin imports only the Go standard library, so there is no external dependency. `traefik_ingress.tf` loads `denyip.go`, `go.mod` and `.traefik.yml` into a ConfigMap and Traefik loads them at start, so nothing is downloaded from GitHub at runtime. `LICENSE` is kept in the directory but not loaded, because the chart's ConfigMap template cannot render its indentation. A checksum annotation restarts the Traefik pods when the files change. The first apply after this was added also rolled the Traefik pods in every environment (rolling update, see `updateStrategy` in the values files), even with no block enabled.

To upgrade, replace `denyip.go`, `go.mod`, `.traefik.yml` and `LICENSE` with the files from the new upstream tag, remove any `require` line from `go.mod`, and update the version in the comment in `traefik_ingress.tf`.

Notes:
- An invalid IP or CIDR in `ipDenyList` makes the middleware fail to build (per the upstream README), so check the values before merging.
- `deny-ip` accepts single IPs and CIDRs (IPv4 and IPv6), not `a-b` ranges.
- Blocked requests get a 403 with an empty body.
