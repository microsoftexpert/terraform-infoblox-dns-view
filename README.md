# 🟦 Infoblox NIOS **DNS View** Terraform Module

> **Creates and manages a single NIOS DNS view (`infoblox_dns_view` / WAPI `view`) — the top-level DNS scope that every zone and record lives inside — and emits a ready-to-wire `dns_view` reference for the rest of the DNS module family.** Built for infoblox **v2.x** / WAPI **v2.12.3**.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12-7B42BC)](https://www.terraform.io)
[![infoblox](https://img.shields.io/badge/infoblox-2.x-00B4D8)](https://registry.terraform.io/providers/infobloxopen/infoblox/latest)
[![module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![resources](https://img.shields.io/badge/resources-1-2E7D32)](#)

---

## 🧩 Overview

- 🟦 Wraps exactly one resource — `infoblox_dns_view.this` (the WAPI `view` object) — in the house four-file layout.
- 🏷️ **`name`** is the primary identity. Unlike a network view, NIOS lets a DNS view be **renamed in place** (no destroy/recreate).
- 🌐 **`network_view`** is the parent scope. It is **immutable** — changing it forces a recreate that orphans every zone and record beneath it.
- 💬 Exposes the universal NIOS fields `comment` and `ext_attrs` (JSON-encoded by the module).
- 🚫 No `ttl` — a view has no TTL of its own; TTL is a per-zone / per-record concern.
- 🔗 Emits `id` (the WAPI reference string) and a purpose-named `dns_view` output for downstream wiring.

> 💡 **Why it matters:** A DNS view is the foundation of all DNS in NIOS. `terraform-infoblox-zone-auth`, `terraform-infoblox-zone-forward`, `terraform-infoblox-zone-delegated`, `terraform-infoblox-dns-records`, and `terraform-infoblox-dtc` all require a `dns_view`. Standing one up here, once, gives every downstream module a single stable reference to consume.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits in the family

This module is the **root of the DNS side** of the suite: it consumes only a parent `network_view` and emits a `dns_view` that every DNS module downstream requires.

```mermaid
flowchart TD
 NV["terraform-infoblox-network-view<br/>(network_view)"]
 DV["terraform-infoblox-dns-view<br/>(this module — WAPI view)"]
 ZA["terraform-infoblox-zone-auth"]
 ZF["terraform-infoblox-zone-forward"]
 ZD["terraform-infoblox-zone-delegated"]
 REC["terraform-infoblox-dns-records"]
 DTC["terraform-infoblox-dtc"]

 NV -->|network_view| DV
 DV -->|dns_view| ZA
 DV -->|dns_view| ZF
 DV -->|dns_view| ZD
 DV -->|dns_view| REC
 DV -->|dns_view| DTC

 classDef me fill:#00B4D8,color:#fff,stroke:#0077A3,stroke-width:2px;
 class DV me;
```

---

## 🧬 What this module builds

One resource — `infoblox_dns_view.this` — a thin renderer over the WAPI `view` object. `name` is mutable (rename in place); `network_view` is immutable (force-new).

```mermaid
flowchart TD
 IN["name (mutable — rename in place)<br/>network_view (immutable)<br/>comment / ext_attrs"]
 THIS["infoblox_dns_view.this<br/>(WAPI view — top-level DNS scope)"]
 ID["id (WAPI _ref, e.g. view/...)"]
 OUT["dns_view (name for downstream DNS modules)"]

 IN --> THIS
 THIS --> ID
 THIS --> OUT

 classDef me fill:#00B4D8,color:#fff,stroke:#0077A3,stroke-width:2px;
 class THIS me;
```

---

## 📁 Module Structure

```
terraform-infoblox-dns-view/
├── providers.tf # required_providers only — NO provider block
├── variables.tf # name, network_view, comment, ext_attrs
├── main.tf # infoblox_dns_view.this
├── outputs.tf # id, name, dns_view, network_view, comment
├── README.md
└── SCOPE.md
```

---

## ⚙️ Quick Start

```hcl
module "dns_view_internal" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name = "internal"
}
```

Wire the parent `network_view` from an upstream module for any non-default network view:

```hcl
module "network_view_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-network-view?ref=v1.0.0"
  name   = "prod"
}

module "dns_view_internal" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name         = "internal"
  network_view = module.network_view_prod.network_view
}
```

---

## 🔑 Required NIOS Permissions

| Role / License | Required for | Notes |
|---|---|---|
| **DNS Admin** (or a group with read/write on the `view` object) | Create, rename, update, and delete the DNS view | Minimum role to manage `infoblox_dns_view`. |
| **Cloud Network Automation** license *(or superuser)* | Auto-creation of the `Terraform Internal ID` EA on first apply | Without the license, the EA must be created manually (see Prerequisites). |
| **Superuser** | Auto-defining missing extensible attributes; required by sibling `infoblox_ip_allocation` / `infoblox_ip_association` modules | Not strictly required for this module if the four EAs already exist on the grid. |

> ⚠️ **Superuser callout:** This module does **not** itself require superuser — DNS Admin is sufficient once the four required EAs exist. Superuser is only needed (a) to auto-create the `Terraform Internal ID` EA, and (b) for the sibling `terraform-infoblox-ip-allocation` / `infoblox_ip_association` resources. Pre-create the EAs (below) and you can run this module under a least-privilege DNS Admin identity.

---

## 📋 NIOS Prerequisites

These extensible attributes (EAs) must exist on the NIOS grid **before `terraform apply`**, or apply fails with a connection/definition error. They are added automatically by the **Cloud Network Automation** license, or created manually.

| # | Extensible Attribute | Type | Notes |
|---|---|---|---|
| 1 | `Tenant ID` | String | Cloud tenant association |
| 2 | `CMP Type` | String | Cloud management platform type |
| 3 | `Cloud API Owned` | List (`True`, `False`) | Marks objects managed via the Cloud API |
| 4 | `Terraform Internal ID` | String, read-only (CR flag) | Required for drift detection when a NIOS reference ID changes outside Terraform |

Create the `Terraform Internal ID` EA via WAPI (run against your grid, **v2.12.3**):

```bash
curl -k -u "$INFOBLOX_USERNAME:$INFOBLOX_PASSWORD" \
 -H "Content-Type: application/json" \
 -X POST "https://$INFOBLOX_SERVER/wapi/v2.12.3/extensibleattributedef" \
 -d '{
 "name": "Terraform Internal ID",
 "type": "STRING",
 "flags": "CR",
 "comment": "Internal ID for Terraform drift detection"
 }'
```

> The `flags": "CR"` makes the attribute **C**loud-API created and **R**ead-only so operators cannot edit it by hand.

---

## 🔌 Typical wiring

```
terraform-infoblox-network-view ──(network_view)──► terraform-infoblox-dns-view ──(dns_view)──► terraform-infoblox-zone-auth
 └───────────► terraform-infoblox-zone-forward
 └───────────► terraform-infoblox-zone-delegated
 └───────────► terraform-infoblox-dns-records
 └───────────► terraform-infoblox-dtc
```

| This module output | Feeds into |
|---|---|
| `id` | `terraform import` and any ID-based cross-module wiring |
| `name` | Diagnostics / display |
| `dns_view` | `terraform-infoblox-zone-auth`, `terraform-infoblox-zone-forward`, `terraform-infoblox-zone-delegated`, `terraform-infoblox-dns-records`, `terraform-infoblox-dtc` |
| `network_view` | Sibling IPAM modules that need the same network view threaded through (passthrough of the upstream `terraform-infoblox-network-view` input) |
| `comment` | Reporting / diagnostics |

This module sits in the **middle** of the DNS chain: it consumes `network_view` from `terraform-infoblox-network-view` upstream, and every DNS module downstream consumes its `dns_view` output.

---

## 🧠 Architecture Notes

**WAPI reference string (`id`).** The primary output `id` is the NIOS WAPI object reference for the `view` object, e.g.:

```
view/ZG5zLnZpZXckLl9kZWZhdWx0:default/true
```

The middle segment is a base64-encoded internal handle; the trailing segment encodes the view name and a default-flag. Treat the whole string as opaque — use it for `terraform import` and reference-by-ID wiring, never parse it.

**Immutable fields (force-new).** `network_view` is fixed at creation. Changing it forces destroy/recreate of the DNS view, which **orphans every zone and record** that referenced it. Choose it before the first apply. `name`, by contrast, is **mutable** — NIOS supports renaming a DNS view in place, so changing `name` updates the object without recreating it.

**Lowercase-only FQDNs (and why this view is the exception).** All DNS **zone** and **record** FQDNs in the suite must be lowercase: NIOS case-folds and matches DNS names case-insensitively, so mixed case causes phantom drift and duplicate-detection failures. A DNS **view name**, however, is an *object name* — not a DNS FQDN — and NIOS preserves its case and permits spaces. Accordingly `name` here is **not** validated as lowercase (only as non-empty and ≤ 64 chars). Reserve the literal name `default` for the NIOS default view.

**`ext_attrs` jsonencode pattern.** Callers always pass a plain `map(string)`. The module encodes it for the provider:

```hcl
ext_attrs = length(var.ext_attrs) > 0 ? jsonencode(var.ext_attrs) : null
```

The `length(...) > 0` guard matters: encoding an empty map yields the literal string `"{}"`, which NIOS stores and then reports as perpetual drift on every subsequent plan. Encoding to `null` instead omits the argument entirely, so an unused EA map is invisible to the diff.

**TTL behavior.** This module has **no `ttl` variable** — a DNS view carries no TTL of its own; TTL is a per-zone / per-record concern handled by `zone_auth` and the record modules. For context, the suite-wide TTL convention used there is: `null` → inherit from the parent zone; `0` → disable caching (TTL of zero); a negative value in state means *unset/inherit*. None of that applies to `infoblox_dns_view`.

**`Terraform Internal ID` EA & drift detection.** The provider stamps each managed object with a `Terraform Internal ID` EA. If an operator manually deletes and recreates the view in NIOS (changing its WAPI reference), Terraform uses this stable internal ID — not the volatile `view/...` reference — to re-locate the object and detect drift rather than losing track of it.

**Eventual consistency.** NIOS is a distributed grid; a freshly created view can take a moment to propagate. A plan run immediately after apply on a busy grid may briefly not see the object — re-running resolves it.

---

## 📚 Example Library (copy-paste)

<details>
<summary><strong>1 · Minimal</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name = "internal"
}
```
</details>

<details>
<summary><strong>2 · With a comment</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name    = "internal"
  comment = "Internal split-horizon DNS view for corp zones"
}
```
</details>

<details>
<summary><strong>3 · With ext_attrs (note: pass a plain map, the module jsonencodes it)</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name = "internal"

  # Plain map(string) — DO NOT pre-encode. The module runs jsonencode internally.
  ext_attrs = {
    "Tenant ID"       = "prod"
    "CMP Type"        = "Terraform"
    "Cloud API Owned" = "True"
  }
}
```
</details>

<details>
<summary><strong>4 · With an explicit (non-default) network_view</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name         = "internal"
  network_view = "prod"
}
```
</details>

<details>
<summary><strong>5 · network_view wired from terraform-infoblox-network-view</strong></summary>

```hcl
module "network_view_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-network-view?ref=v1.0.0"
  name   = "prod"
}

module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name         = "internal"
  network_view = module.network_view_prod.network_view
}
```
</details>

<details>
<summary><strong>6 · Split-horizon: internal + external views in one network view</strong></summary>

```hcl
module "dns_view_internal" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name         = "internal"
  network_view = "default"
  comment      = "Trusted internal resolvers"
}

module "dns_view_external" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name         = "external"
  network_view = "default"
  comment      = "Internet-facing authoritative view"
}
```
</details>

<details>
<summary><strong>7 · for_each over a map of views</strong></summary>

```hcl
locals {
  dns_views = {
    internal = "Trusted internal resolvers"
    external = "Internet-facing authoritative view"
    dmz      = "Perimeter / DMZ resolution"
  }
}

module "dns_views" {
  source   = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"
  for_each = local.dns_views

  name    = each.key
  comment = each.value
}
```
</details>

<details>
<summary><strong>8 · Renaming a view in place (mutable name — no recreate)</strong></summary>

```hcl
# Before: name = "corp-internal"
# After: name = "internal" → NIOS renames the object; the WAPI id is preserved.
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name = "internal"
}
```
</details>

<details>
<summary><strong>9 · Governance EAs for chargeback / ownership</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"

  name    = "internal"
  comment = "Owned by Platform Networking"

  ext_attrs = {
    "Tenant ID"       = "platform-networking"
    "CMP Type"        = "Terraform"
    "Cloud API Owned" = "True"
  }
}
```
</details>

<details>
<summary><strong>10 · Consuming the dns_view output downstream (zone_auth)</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"
  name   = "internal"
}

module "zone_corp" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-zone-auth?ref=v1.0.0"

  fqdn     = "corp.example.com"       # lowercase — zone FQDN
  dns_view = module.dns_view.dns_view # wire the view name through
}
```
</details>

<details>
<summary><strong>11 · End-to-end composition: network_view → dns_view → zone → records</strong></summary>

```hcl
module "network_view_prod" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-network-view?ref=v1.0.0"
  name   = "prod"
}

module "dns_view" {
  source       = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"
  name         = "internal"
  network_view = module.network_view_prod.network_view

  ext_attrs = {
    "Tenant ID"       = "prod"
    "CMP Type"        = "Terraform"
    "Cloud API Owned" = "True"
  }
}

module "zone_corp" {
  source   = "git::https://github.com/microsoftexpert/terraform-infoblox-zone-auth?ref=v1.0.0"
  fqdn     = "corp.example.com"
  dns_view = module.dns_view.dns_view
}

module "records_corp" {
  source   = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-records?ref=v1.0.0"
  dns_view = module.dns_view.dns_view

  a_records = {
    www = { fqdn = "www.corp.example.com", ip_addr = "10.10.10.10" }
  }
}
```
</details>

<details>
<summary><strong>12 · Wire into a forward zone (terraform-infoblox-zone-forward)</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"
  name   = "internal"
}

module "zone_fwd_partner" {
  source   = "git::https://github.com/microsoftexpert/terraform-infoblox-zone-forward?ref=v1.0.0"
  fqdn     = "partner.example.com"
  dns_view = module.dns_view.dns_view # ← wired from this module

  forward_to = [
    { name = "ns1.partner.example.com", address = "10.0.0.1" },
  ]
}
```
</details>

<details>
<summary><strong>13 · Wire into a delegated zone (terraform-infoblox-zone-delegated)</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"
  name   = "internal"
}

module "zone_delegated_subdomain" {
  source   = "git::https://github.com/microsoftexpert/terraform-infoblox-zone-delegated?ref=v1.0.0"
  fqdn     = "eng.corp.example.com"
  dns_view = module.dns_view.dns_view # ← wired from this module

  delegate_to = [
    { name = "ns-1488.awsdns-58.org", address = "10.1.1.1" },
  ]
}
```
</details>

<details>
<summary><strong>14 · Wire into the DNS records aggregation module (terraform-infoblox-dns-records)</strong></summary>

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"
  name   = "internal"
}

module "records_corp" {
  source   = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-records?ref=v1.0.0"
  dns_view = module.dns_view.dns_view # ← module-level default for every record collection

  cname_records = {
    intranet = { alias = "intranet.corp.example.com", canonical = "www.corp.example.com" }
  }
}
```
</details>

<details>
<summary><strong>15 · Wire into a DTC LBDN (terraform-infoblox-dtc)</strong></summary>

`infoblox_dtc_lbdn` uses `dns_view` as the default view for any linked `auth_zones` entry that does not set its own.

```hcl
module "dns_view" {
  source = "git::https://github.com/microsoftexpert/terraform-infoblox-dns-view?ref=v1.0.0"
  name   = "internal"
}

module "dtc_web" {
  source    = "git::https://github.com/microsoftexpert/terraform-infoblox-dtc?ref=v1.0.0"
  name      = "web-lbdn"
  dns_view  = module.dns_view.dns_view # ← wired from this module
  lb_method = "ROUND_ROBIN"
  types     = ["A"]

  auth_zones = [
    { fqdn = "corp.example.com" },
  ]
}
```
</details>

> ℹ️ **Next-available IP** examples do not apply to this module — DNS views allocate no IP addresses. See `terraform-infoblox-ip-allocation` / the `ipv4_network` modules for the `next_available_ip` (CIDR-only) pattern.

---

## 📦 Inputs (high-level)

| Name | Type | Default | Required | Description |
|---|---|---|:---:|---|
| `name` | `string` | — | ✅ | DNS view name (object name, mixed-case allowed, ≤ 64 chars). Mutable — renamable in place. |
| `network_view` | `string` | `"default"` | — | Parent network view. **Immutable** — change forces recreate. |
| `comment` | `string` | `null` | — | Human-readable description. Modifiable without recreate. |
| `ext_attrs` | `map(string)` | `{}` | — | NIOS extensible attributes; JSON-encoded by the module (empty map → omitted). |

---

## 🧾 Outputs

| Output | Description | Typically consumed by |
|---|---|---|
| `id` | **Primary.** WAPI object reference (`view/...`) — use for import & reference-by-ID. | Any module needing the WAPI ref |
| `name` | The DNS view name as stored in NIOS. | Diagnostics / display |
| `dns_view` | The view name in the exact shape downstream DNS modules expect. | `zone_auth`, `zone_forward`, `zone_delegated`, `dns_records`, `dtc` |
| `network_view` | Passthrough of the parent network view. | Sibling IPAM modules |
| `comment` | The comment set on the view (`null` if none). | Diagnostics / display |

---

## 🧱 Design Principles

- **Single resource named `this`** — one module, one `infoblox_dns_view`.
- **No `provider {}` block** — grid credentials come from the root/pipeline (`INFOBLOX_SERVER` / `_USERNAME` / `_PASSWORD`).
- **Variable order is house style** — identity (`name`) → parent scope (`network_view`) → universal optional fields (`comment`, `ext_attrs`).
- **`id` is the canonical identifier** — never `object_id` (that's an azuread convention).
- **Universal NIOS fields everywhere** — `comment` + `ext_attrs`; no Azure-style `tags`.
- **Total renderer** — no `dynamic` blocks because the `view` schema has no nested/repeating blocks and no provider timeouts.

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

> ⚠️ `terraform plan` / `apply` require a **live NIOS grid endpoint** and the env-var credentials below. They cannot run offline.

```bash
export INFOBLOX_SERVER="grid.example.com"
export INFOBLOX_USERNAME="svc-terraform"
export INFOBLOX_PASSWORD="••••••••" # sensitive — never commit
# optional: SSLMODE=true WAPI_VERSION=2.12.3
```

---

## 🔍 Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Unknown extensible attribute "Terraform Internal ID"` (or connection error on apply) | One of the four required EAs is missing from the grid | Create them (Cloud Network Automation license or the cURL command above). |
| Perpetual `ext_attrs` drift showing `"{}"` | An empty map was pre-encoded somewhere upstream | Pass a plain `map(string)`; the module's `length > 0` guard emits `null` for empty maps. |
| Plan wants to **destroy & recreate** the view | `network_view` changed (immutable) | Revert `network_view`; if a move is truly intended, expect all child zones/records to be orphaned and re-create them. |
| WAPI `401 / Authorization Required` | Bad/missing `INFOBLOX_USERNAME` / `INFOBLOX_PASSWORD`, or insufficient role | Verify env vars; ensure the identity has DNS Admin rights on the `view` object. |
| Duplicate-view / case-mismatch confusion vs. zones | Treating the view name like a DNS FQDN | View names are object names (case-preserved); only zone/record FQDNs must be lowercase. |
| `terraform import` can't find the object | Wrong reference string | Import with the full `id`, e.g. `terraform import module.dns_view.infoblox_dns_view.this 'view/ZG5z...:internal/false'`. |
| Object not visible on a plan right after apply | Grid eventual consistency | Re-run plan; allow propagation across grid members. |

---

## 🔗 Related Docs

- [`infoblox_dns_view` resource](https://registry.terraform.io/providers/infobloxopen/infoblox/latest/docs/resources/dns_view)
- [`terraform-infoblox-network-view`](https://github.com/microsoftexpert/terraform-infoblox-network-view) — upstream parent scope
- [`terraform-infoblox-zone-auth`](https://github.com/microsoftexpert/terraform-infoblox-zone-auth) — primary downstream consumer
- [Infoblox NIOS documentation](https://docs.infoblox.com/space/NIOS) — EA setup, WAPI reference
- `SCOPE.md` (this repo) — scope, permissions, and gotchas

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
