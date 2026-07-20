###############################################################################
# tf_mod_infoblox_dns_view — main
#
# Thin, total renderer over the `infoblox_dns_view` (WAPI `view`) object.
# Single resource named `this`.
#
# The `view` schema is intentionally small: a name (mutable — NIOS allows
# renaming in place), an immutable parent network_view, an optional comment,
# and optional extensible attributes. There are no nested or repeating blocks
# and no provider-supported timeouts, so there is nothing to render via
# `dynamic` here.
###############################################################################

resource "infoblox_dns_view" "this" {
 # Mutable identity — NIOS allows renaming a DNS view in place (no recreate).
 name = var.name

 # IMMUTABLE — changing network_view forces destroy/recreate (see variables.tf).
 network_view = var.network_view

 # null is rendered as "unset"; the comment may be added/changed/removed later.
 comment = var.comment

 # Caller passes a map(string); encode only when non-empty so an unused EA map
 # never produces "{}" drift on subsequent plans.
 ext_attrs = length(var.ext_attrs) > 0 ? jsonencode(var.ext_attrs): null
}
