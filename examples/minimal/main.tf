module "defender_for_identity" {
  source = "../.."

  # The smallest valid call: one tenant setting. Microsoft recommends automatic Windows auditing,
  # and it needs no sensor names, so the example applies to any tenant with Defender for Identity.
  automatic_windows_auditing = true
}
