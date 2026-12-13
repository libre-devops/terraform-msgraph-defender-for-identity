output "automatic_windows_auditing" {
  description = "Whether automatic Windows auditing is on, as Graph returned it."
  value       = module.defender_for_identity.automatic_windows_auditing
}
