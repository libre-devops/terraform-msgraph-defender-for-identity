variable "automatic_windows_auditing" {
  description = "Whether Defender for Identity sets the Windows audit policies its sensors need."
  type        = bool
  default     = true
}

variable "sensor_candidate_activation" {
  description = "How servers that can run a sensor become sensors: automated or manual."
  type        = string
  default     = "manual"
}

variable "sensor_candidates_to_activate" {
  description = "Server ids of sensor candidates to activate. Empty activates none, so the example applies anywhere."
  type        = list(string)
  default     = []
}

variable "sensors" {
  description = "Settings for existing sensors, keyed by display name. Empty configures none, so the example applies anywhere."
  type = map(object({
    description                 = optional(string)
    domain_controller_dns_names = optional(list(string))
    delayed_updates             = optional(bool)
  }))
  default = {}
}
