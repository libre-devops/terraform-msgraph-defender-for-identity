# Each sensor named, looked up by its display name, so a typo fails the plan naming the sensor. The
# settings the sensor's type and version cannot take fail here too, before Graph refuses them.
data "msgraph_resource" "sensor" {
  for_each = var.sensors

  url         = "security/identities/sensors"
  api_version = var.api_version

  query_parameters = {
    "$filter" = ["displayName eq '${replace(each.key, "'", "''")}'"]
  }

  response_export_values = {
    id                = "value[0].id"
    sensor_type       = "value[0].sensorType"
    version           = "value[0].version"
    settings          = "value[0].settings"
    health_status     = "value[0].healthStatus"
    deployment_status = "value[0].deploymentStatus"
  }

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  timeouts {
    read = var.timeouts.read
  }

  lifecycle {
    postcondition {
      condition     = try(self.output.id, null) != null
      error_message = "No Defender for Identity sensor is named \"${each.key}\". Use the display name the portal shows (Settings, Identities, Sensors)."
    }

    postcondition {
      condition     = each.value.domain_controller_dns_names == null || try(self.output.sensor_type, "") != "domainControllerIntegrated"
      error_message = "Sensor \"${each.key}\" runs on a domain controller, which watches itself: domain_controller_dns_names is for standalone, AD FS, AD CS and Entra Connect sensors."
    }

    postcondition {
      condition     = (each.value.domain_controller_dns_names == null && each.value.delayed_updates == null) || try(tonumber(split(".", self.output.version)[0]) < 3, true)
      error_message = "Sensor \"${each.key}\" is version 3 or later, which takes only a description: Graph cannot set its domain controllers or delayed updates."
    }
  }
}

# Sensor settings: the given ones laid over the sensor's current values, since Graph keeps them as
# one object.
resource "msgraph_update_resource" "sensor" {
  for_each = var.sensors

  url                     = "security/identities/sensors/${local.sensor_ids[each.key]}"
  api_version             = var.api_version
  body                    = { settings = local.sensor_settings[each.key] }
  update_method           = "PATCH"
  ignore_missing_property = true

  response_export_values = {
    settings = "settings"
  }

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  timeouts {
    create = var.timeouts.create
    delete = var.timeouts.delete
    read   = var.timeouts.read
    update = var.timeouts.update
  }
}

# Automatic Windows auditing and how new sensors activate: two settings for the tenant. Graph takes
# only a POST for each, to the address it reads them from, so they are actions, run when the value
# changes. The body leaves out its own type: Graph refuses one that names it.
resource "msgraph_resource_action" "auto_auditing" {
  count = var.automatic_windows_auditing == null ? 0 : 1

  resource_url = "security/identities/settings"
  action       = "autoAuditingConfiguration"
  method       = "POST"
  when         = "apply"
  api_version  = var.api_version
  body = {
    isAutomatic = var.automatic_windows_auditing
  }

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  timeouts {
    create = var.timeouts.create
    delete = var.timeouts.delete
  }
}

resource "msgraph_resource_action" "candidate_activation" {
  count = var.sensor_candidate_activation == null ? 0 : 1

  resource_url = "security/identities"
  action       = "sensorCandidateActivationConfiguration"
  method       = "POST"
  when         = "apply"
  api_version  = var.api_version
  body = {
    activationMode = var.sensor_candidate_activation
  }

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  timeouts {
    create = var.timeouts.create
    delete = var.timeouts.delete
  }
}

# Terraform does not read an action back, so each setting is read here, after it is set, and the
# checks in checks.tf warn when the tenant no longer matches. Read only when the module manages it.
data "msgraph_resource" "auto_auditing" {
  count = var.automatic_windows_auditing == null ? 0 : 1

  url         = "security/identities/settings/autoAuditingConfiguration"
  api_version = var.api_version

  response_export_values = {
    is_automatic = "isAutomatic"
  }

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  timeouts {
    read = var.timeouts.read
  }

  depends_on = [msgraph_resource_action.auto_auditing]
}

data "msgraph_resource" "candidate_activation" {
  count = var.sensor_candidate_activation == null ? 0 : 1

  url         = "security/identities/sensorCandidateActivationConfiguration"
  api_version = var.api_version

  response_export_values = {
    activation_mode = "activationMode"
  }

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  timeouts {
    read = var.timeouts.read
  }

  depends_on = [msgraph_resource_action.candidate_activation]
}

# Activate each sensor candidate named, once.
resource "msgraph_resource_action" "activate_candidate" {
  for_each = toset(var.sensor_candidates_to_activate)

  resource_url = "security/identities/sensorCandidates"
  action       = "activate"
  method       = "POST"
  when         = "apply"
  api_version  = var.api_version
  body = {
    serverIds = [each.value]
  }

  retry = var.retry_error_message_regex == null ? null : { error_message_regex = var.retry_error_message_regex }

  timeouts {
    create = var.timeouts.create
    delete = var.timeouts.delete
  }

  depends_on = [msgraph_resource_action.candidate_activation]
}
