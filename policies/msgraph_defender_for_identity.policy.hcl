# The audit setting Defender for Identity needs to see attacks. In an HCP Terraform or Terraform Enterprise policy
# set it is checked wherever a plan writes autoAuditingConfiguration with msgraph_resource_action, whichever module
# or resource block it comes from.
policy {
  required_providers {
    msgraph = {
      source  = "Microsoft/msgraph"
      version = ">= 0.6.0, < 1.0.0"
    }
  }
}

resource_policy "msgraph_resource_action" "defender_for_identity_auto_auditing_on" {
  enforcement_level = "advisory"

  locals {
    # The address may be given whole or split between resource_url and action, with a slash in front or not.
    parts   = attrs.action != null ? [attrs.resource_url, attrs.action] : [attrs.resource_url]
    address = core::lower(core::trimprefix(core::join("/", local.parts), "/"))
  }

  filter = local.address == "security/identities/settings/autoauditingconfiguration"

  enforce {
    condition     = core::try(attrs.body.isAutomatic, null) == true
    error_message = "Set isAutomatic to true (automatic_windows_auditing in the Libre DevOps module), so that version 3 sensors turn on the Windows auditing that Defender for Identity detects attacks with. Ignore this if you set the audit policies yourself, as version 2 sensors need."
  }
}
