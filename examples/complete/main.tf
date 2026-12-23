module "defender_for_identity" {
  source = "../.."

  automatic_windows_auditing = var.automatic_windows_auditing

  # Manual, the example's default, is the cautious mode: a server becomes a sensor only when someone
  # activates it, here through sensor_candidates_to_activate or in the portal.
  sensor_candidate_activation   = var.sensor_candidate_activation
  sensor_candidates_to_activate = var.sensor_candidates_to_activate

  # Sensor names belong to each tenant, so they come in as a variable. For example:
  #   sensors = {
  #     "lon-sensor-01" = {
  #       description                 = "Standalone sensor, London"
  #       domain_controller_dns_names = ["dc1.corp.example.com", "dc2.corp.example.com"]
  #       delayed_updates             = true
  #     }
  #   }
  sensors = var.sensors

  api_version               = "v1.0"
  retry_error_message_regex = ["TooManyRequests"]

  timeouts = {
    create = "10m"
    update = "10m"
  }
}
