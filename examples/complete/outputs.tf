output "automatic_windows_auditing" {
  description = "Whether automatic Windows auditing is on, as Graph returned it."
  value       = module.defender_for_identity.automatic_windows_auditing
}

output "sensor_candidate_activation" {
  description = "How sensor candidates activate, as Graph returned it."
  value       = module.defender_for_identity.sensor_candidate_activation
}

output "sensor_candidates_activated" {
  description = "The sensor candidates the module activated."
  value       = module.defender_for_identity.sensor_candidates_activated
}

output "sensors" {
  description = "Each sensor configured, with its type, version, health and the settings sent."
  value       = module.defender_for_identity.sensors
}
