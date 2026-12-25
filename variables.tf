variable "api_version" {
  description = "Microsoft Graph API version for every call. The Defender for Identity settings this module manages are in v1.0."
  type        = string
  default     = "v1.0"

  validation {
    condition     = contains(["beta", "v1.0"], var.api_version)
    error_message = "api_version must be beta or v1.0."
  }
}

variable "automatic_windows_auditing" {
  description = <<DESC
Whether Defender for Identity configures the Windows audit policies its sensors need on its own,
so the domain controllers log the events it detects with. True turns it on, false off, and null
leaves the tenant's setting as it is. Graph sets this with an action, not an update, so a change made
in the portal is not undone by the next apply: a check warns instead.
DESC
  type        = bool
  default     = null
}

variable "retry_error_message_regex" {
  description = <<DESC
Regular expressions for errors from Graph to retry on, beyond the ones the provider always retries
(408, 429 and 5xx). Null or an empty list retries only those. Each is looked for in the status, the
error code and the message of an answer that failed, such as "does not exist". One that fits a 404
makes a refresh of something deleted outside Terraform wait until the read timeout.
DESC
  type        = list(string)
  default     = null
}

variable "sensor_candidate_activation" {
  description = <<DESC
How servers that can run a sensor (a domain controller with the Defender for Endpoint agent, for
example) become sensors: automated activates them as they appear, manual waits for someone to
activate each, here through sensor_candidates_to_activate or in the portal. Null leaves the
tenant's setting as it is. Graph sets this with an action, not an update, so a change made in the
portal is not undone by the next apply: a check warns instead.
DESC
  type        = string
  default     = null

  validation {
    condition     = var.sensor_candidate_activation == null || contains(["automated", "manual"], coalesce(var.sensor_candidate_activation, "-"))
    error_message = "sensor_candidate_activation must be automated or manual."
  }
}

variable "sensor_candidates_to_activate" {
  description = <<DESC
Server ids of sensor candidates to activate, as the portal and Graph's sensorCandidates list them.
Each is activated once, when it is added here; removing an id does not deactivate the sensor.
DESC
  type        = list(string)
  default     = []

  validation {
    condition     = length(distinct(var.sensor_candidates_to_activate)) == length(var.sensor_candidates_to_activate)
    error_message = "sensor_candidates_to_activate lists a server id more than once."
  }

  validation {
    condition     = alltrue([for id in var.sensor_candidates_to_activate : length(trimspace(id)) > 0])
    error_message = "sensor_candidates_to_activate holds an empty server id."
  }
}

variable "sensors" {
  description = <<DESC
Settings for existing sensors, keyed by the sensor's display name, as the portal shows it. Sensors
come from installing the agent, so the module only configures them, and a name with no sensor fails
the plan. Each takes:

- description: free text, for every sensor.
- domain_controller_dns_names: the domain controllers a standalone, AD FS, AD CS or Entra Connect
  sensor watches. Not for a domain controller sensor, and not for version 3 sensors.
- delayed_updates: true holds the sensor's updates back by 72 hours, for a staged rollout. Not for
  version 3 sensors.

Graph keeps these as one object, so the module sends a sensor's current values for the settings
not given, and a setting left out keeps its value.
DESC
  type = map(object({
    description                 = optional(string)
    domain_controller_dns_names = optional(list(string))
    delayed_updates             = optional(bool)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, s in var.sensors : s.description != null || s.domain_controller_dns_names != null || s.delayed_updates != null
    ])
    error_message = "Each sensors entry must set at least one of description, domain_controller_dns_names or delayed_updates."
  }

  validation {
    condition = alltrue(flatten([
      for k, s in var.sensors : [
        for n in coalesce(s.domain_controller_dns_names, []) : can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,62})(\\.[A-Za-z0-9]([A-Za-z0-9-]{0,62}))+$", n))
      ]
    ]))
    error_message = "domain_controller_dns_names must be fully qualified names, such as dc1.corp.example.com."
  }
}

variable "timeouts" {
  description = "Timeouts for each call's create, read, update and delete, as Go durations such as 5m. Unset keys use the provider's defaults."
  type = object({
    create = optional(string)
    delete = optional(string)
    read   = optional(string)
    update = optional(string)
  })
  default = {}
}
