###############################################################################
# tf_mod_infoblox_dns_view — variables
#
# A NIOS DNS view is the top-level DNS scope: every authoritative zone,
# forward/delegated zone, and DNS record lives inside exactly one DNS view.
# This module wraps the `infoblox_dns_view` (WAPI `view`) object. It emits a
# `dns_view` output that downstream DNS modules wire into their own `dns_view`
# input.
#
# A DNS view itself lives inside exactly one network view, so this module DOES
# take an upstream `network_view` reference (the parent scope) — but it is NOT
# an IPAM resource and does NOT carry a `ttl` (a view has no TTL of its own;
# TTL is a per-record / per-zone concern).
#
# Variable order (house style):
# 1. name — the primary identity
# 2. network_view — the recurring parent scope reference
# 3. required args — (none for this resource)
# 4. optional config — comment, ext_attrs (universal NIOS fields)
#
# The provider exposes no operation timeouts on the `view` object, so there is
# no `timeouts` variable.
###############################################################################

variable "name" {
 description = <<-EOT
 Name of the DNS view as shown in the NIOS appliance (the `view` WAPI object
 name). This is the value downstream DNS modules (tf_mod_infoblox_zone_auth,
 tf_mod_infoblox_zone_forward, tf_mod_infoblox_zone_delegated,
 tf_mod_infoblox_dns_records) wire into their own `dns_view` input.

 Unlike a network view, NIOS DOES allow a DNS view to be renamed in place:
 changing this value updates the object without destroying it (no recreate).

 Note: a DNS view name is an object name, not a DNS FQDN. NIOS does not
 case-fold view names and they may contain mixed case and spaces, so this
 value is NOT validated as lowercase (contrast with zone/record FQDNs, which
 must be lowercase). Avoid the reserved name "default" for non-default views.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.name)) > 0
 error_message = "name must be a non-empty string (leading/trailing whitespace alone is not a valid DNS view name)."
 }

 validation {
 condition = length(var.name) <= 64
 error_message = "name must be 64 characters or fewer to satisfy the NIOS DNS view name limit."
 }
}

variable "network_view" {
 description = <<-EOT
 The network view in NIOS that this DNS view belongs to. Wire from
 tf_mod_infoblox_network_view (its `network_view` output) for non-default
 network views; defaults to "default" (the NIOS default network view).

 # IMMUTABLE — the parent network view is fixed at creation. Changing this
 value forces Terraform to destroy and recreate the DNS view, which orphans
 every zone and record that referenced it. Choose it carefully before the
 first apply.
 EOT
 type = string
 default = "default"

 validation {
 condition = length(trimspace(var.network_view)) > 0
 error_message = "network_view must be a non-empty string (use \"default\" for the NIOS default network view)."
 }
}

# ---------------------------------------------------------------------------
# Universal NIOS fields — present on every tf_mod_infoblox_* module.
# ---------------------------------------------------------------------------

variable "comment" {
 description = <<-EOT
 Human-readable description of this DNS view in NIOS. Optional.

 null / omitted = no comment is set on the object. May be modified or
 removed on a later apply without recreating the DNS view.
 EOT
 type = string
 default = null
}

variable "ext_attrs" {
 description = <<-EOT
 NIOS Extensible Attributes (EAs) as a map of string key/value pairs.

 The module JSON-encodes this map before passing it to the provider's
 `ext_attrs` argument; callers always pass a plain `map(string)`, never a
 pre-encoded string. An empty map ({}) is encoded as `null` (the argument is
 omitted) so that unused EAs never appear as drift on subsequent plans.

 The EA keys used must already be defined in the NIOS grid (see the four
 required EAs in SCOPE.md / the module README).

 Example:
 {
 "Tenant ID" = "prod"
 "CMP Type" = "Terraform"
 "Cloud API Owned" = "True"
 }
 EOT
 type = map(string)
 default = {}
}
