output "automatic_windows_auditing" {
  description = "Whether automatic Windows auditing is on, as Graph returned it after the apply. Null when the module does not manage it."
  value       = try(msgraph_update_resource.auto_auditing[0].output.is_automatic, null)
}

output "sensor_candidates_activated" {
  description = "The server ids of the sensor candidates this module activated."
  value       = sort(keys(msgraph_resource_action.activate_candidate))
}

output "sensors" {
  description = "Each sensor configured, by display name: its id, type, version, health and deployment status, and the settings sent."
  value = {
    for k, s in var.sensors : k => {
      deployment_status = try(data.msgraph_resource.sensor[k].output.deployment_status, null)
      health_status     = try(data.msgraph_resource.sensor[k].output.health_status, null)
      id                = local.sensor_ids[k]
      sensor_type       = try(data.msgraph_resource.sensor[k].output.sensor_type, null)
      settings          = local.sensor_settings[k]
      version           = try(data.msgraph_resource.sensor[k].output.version, null)
    }
  }
}
