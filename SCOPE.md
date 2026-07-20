# SCOPE — `terraform-infoblox-dns-view`

**Type:** standalone (single-resource)
**Domain:** dns_view
**Provider:** `infobloxopen/infoblox` `>= 2.5.0, < 3.0` · WAPI **v2.12.3**

---

## Resource managed

This module manages exactly one `infoblox_*` resource:

| Resource | Name | WAPI object | Notes |
|---|---|---|---|
| `infoblox_dns_view` | `this` | `view` | The top-level DNS scope. `name` is mutable (rename in place); `network_view` is immutable (force-new). |

Nothing else is created, looked up, or consumed by reference beyond the parent
`network_view` string passed in.

---

## Required NIOS permissions

| Role / License | Required for | Notes |
|---|---|---|
| **DNS Admin** (read/write on the `view` object) | Create, rename, update, delete the DNS view | Minimum role to use this module. |
| **Cloud Network Automation** license *(or superuser)* | Auto-creating the `Terraform Internal ID` EA on first apply | Skip if the four EAs already exist on the grid. |
| **Superuser** | Auto-defining missing EAs; required by sibling `infoblox_ip_allocation` / `infoblox_ip_association` | **Not** required by this module once the four EAs exist — run least-privilege DNS Admin. |

> ⚠️ Superuser is **not** needed for `infoblox_dns_view` itself. Pre-create the
> four EAs below and a DNS Admin identity is sufficient. Superuser only matters
> for EA auto-creation and for the IP-allocation/association modules.

Credentials are supplied at the root/pipeline level via env vars
(`INFOBLOX_SERVER`, `INFOBLOX_USERNAME`, `INFOBLOX_PASSWORD`; optional `SSLMODE`,
`WAPI_VERSION`). The module declares no `provider {}` block and emits no
credentials.

---

## NIOS Prerequisites (four required EAs)

Must exist on the grid before `terraform apply`, or apply fails with a
connection/definition error. Added by the **Cloud Network Automation** license,
or created manually.

| # | Extensible Attribute | Type | Notes |
|---|---|---|---|
| 1 | `Tenant ID` | String | Cloud tenant association |
| 2 | `CMP Type` | String | Cloud management platform type |
| 3 | `Cloud API Owned` | List (`True`, `False`) | Marks Cloud-API-managed objects |
| 4 | `Terraform Internal ID` | String, read-only (CR flag) | Drift detection when a NIOS ref ID changes outside Terraform |

Create `Terraform Internal ID` via WAPI (v2.12.3):

```bash
curl -k -u "$INFOBLOX_USERNAME:$INFOBLOX_PASSWORD" \
  -H "Content-Type: application/json" \
  -X POST "https://$INFOBLOX_SERVER/wapi/v2.12.3/extensibleattributedef" \
  -d '{"name":"Terraform Internal ID","type":"STRING","flags":"CR","comment":"Internal ID for Terraform drift detection"}'
```

---

## Consumes

| Input | Type | Source module |
|---|---|---|
| `network_view` | `string` | `terraform-infoblox-network-view` (`network_view` output); defaults to `"default"` |

---

## Emits

| Output | Description | Typically consumed by |
|---|---|---|
| `id` | **Primary.** WAPI object reference (`view/...`) | Imports / reference-by-ID wiring |
| `name` | DNS view name as stored in NIOS | Diagnostics / display |
| `dns_view` | View name in the shape downstream DNS modules expect | `terraform-infoblox-zone-auth`, `_zone_forward`, `_zone_delegated`, `_dns_records`, `_dtc` |
| `network_view` | Passthrough of the parent network view | Sibling IPAM modules |
| `comment` | The comment on the view (`null` if none) | Diagnostics / display |

---

## Provider gotchas (from authoring)

- **`network_view` is immutable (force-new).** Changing it destroys and recreates
  the view, orphaning every zone and record beneath it. `name` is the opposite —
  NIOS renames a DNS view in place, so changing `name` does not recreate.
- **View name ≠ FQDN.** A DNS view name is an *object name*: NIOS preserves case
  and allows spaces, so `name` is validated only as non-empty / ≤ 64 chars — **not**
  lowercase. Contrast with zone/record FQDNs, which must be lowercase because NIOS
  case-folds DNS names. Avoid the reserved name `default` for non-default views.
- **`ext_attrs` empty-map guard.** Encoding `{}` yields the literal `"{}"`, which
  NIOS stores and reports as perpetual drift. The module uses
  `length(var.ext_attrs) > 0 ? jsonencode(var.ext_attrs) : null` so empty maps are
  omitted entirely. Callers pass a plain `map(string)`, never a pre-encoded string.
- **No `ttl`.** A view has no TTL of its own; TTL is per-zone / per-record. There is
  deliberately no `ttl` variable and no `timeouts` block (the `view` object exposes
  no operation timeouts).
- **`id` format is opaque.** WAPI ref looks like
  `view/ZG5zLnZpZXckLl9kZWZhdWx0:default/true` — base64 internal handle plus a
  name/default segment. Use it whole for import; never parse it.
- **`Terraform Internal ID` drift detection.** The provider stamps the object with
  this EA so a manual delete/recreate in NIOS (which changes the WAPI ref) is still
  tracked via the stable internal ID.
- **Eventual consistency.** A plan immediately after apply on a busy grid may not
  see the new view; re-run to resolve.
