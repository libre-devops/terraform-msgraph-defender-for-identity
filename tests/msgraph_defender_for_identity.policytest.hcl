policytest {
  targets = ["msgraph_defender_for_identity.policy.hcl"]
}

# What the module's minimal example builds. The module writes nothing until the input is set.
resource "msgraph_resource_action" "auto_auditing_on" {
  attrs = {
    resource_url = "security/identities/settings"
    action       = "autoAuditingConfiguration"
    body         = { isAutomatic = true }
  }
}

resource "msgraph_resource_action" "auto_auditing_off" {
  expect_failure = true
  attrs = {
    resource_url = "security/identities/settings"
    action       = "autoAuditingConfiguration"
    body         = { isAutomatic = false }
  }
}

resource "msgraph_resource_action" "whole_address_in_resource_url" {
  expect_failure = true
  attrs = {
    resource_url = "security/identities/settings/autoAuditingConfiguration"
    action       = null
    body         = { isAutomatic = false }
  }
}

resource "msgraph_resource_action" "address_split_elsewhere" {
  expect_failure = true
  attrs = {
    resource_url = "/security/identities"
    action       = "settings/autoAuditingConfiguration"
    body         = { isAutomatic = false }
  }
}

resource "msgraph_resource_action" "setting_left_out" {
  expect_failure = true
  attrs = {
    resource_url = "security/identities/settings"
    action       = "autoAuditingConfiguration"
    body         = {}
  }
}

# Other Graph actions are left alone.
resource "msgraph_resource_action" "candidate_activation" {
  attrs = {
    resource_url = "security/identities"
    action       = "sensorCandidateActivationConfiguration"
    body         = { activationMode = "manual" }
  }
}
