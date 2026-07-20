###############################################################################
# tf_mod_infoblox_dns_view — outputs
#
# Primary output is `id`: the WAPI object reference string used for all
# cross-module wiring. `dns_view` re-emits the name in the exact shape
# downstream DNS modules (zone_auth, zone_forward, zone_delegated,
# dns_records) consume as their own `dns_view` input. `network_view` re-emits
# the parent scope for callers that need to thread it further.
###############################################################################

output "id" {
 description = <<-EOT
 The WAPI object reference of the DNS view (e.g.
 "view/ZG5zLnZpZXckLl9kZWZhdWx0:default/true"). This is the canonical
 identifier; use it for imports and any reference-by-ID wiring.
 EOT
 value = infoblox_dns_view.this.id
}

output "name" {
 description = "The DNS view name as stored in NIOS."
 value = infoblox_dns_view.this.name
}

output "dns_view" {
 description = <<-EOT
 The DNS view name, named to match the `dns_view` input expected by
 downstream DNS modules (tf_mod_infoblox_zone_auth, tf_mod_infoblox_zone_forward,
 tf_mod_infoblox_zone_delegated, tf_mod_infoblox_dns_records). Wire this output
 directly into their `dns_view` argument.
 EOT
 value = infoblox_dns_view.this.name
}

output "network_view" {
 description = <<-EOT
 The network view this DNS view belongs to (passthrough of the parent scope).
 Re-emitted so callers can thread the same network_view into sibling IPAM
 modules without re-declaring it.
 EOT
 value = infoblox_dns_view.this.network_view
}

output "comment" {
 description = "The comment set on the DNS view (null if none)."
 value = infoblox_dns_view.this.comment
}
