<!--
  Header for the complete example README. Edit this file, then run `just docs`
  (or ./Sort-LdoTerraform.ps1 -IncludeExamples) to regenerate the section between the markers.
  The example's main.tf is embedded into the README automatically (see .terraform-docs.yml).
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="200">
    </picture>
  </a>
</div>

# Complete example

Every setting: automatic Windows auditing, sensor candidates activated by hand, and the sensors and
candidates given as variables, since their names belong to each tenant. With the variables left
empty it changes the two tenant settings and nothing else. Destroying it leaves the settings as
applied: run it in a test tenant. Needs Microsoft Graph's
`SecurityIdentitiesAutoConfig.ReadWrite.All` and `SecurityIdentitiesSensors.ReadWrite.All`.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
module "defender_for_identity" {
  source = "../.."

  automatic_windows_auditing = true

  # Manual is the cautious mode: a server becomes a sensor only when someone activates it, here
  # through sensor_candidates_to_activate or in the portal.
  sensor_candidate_activation   = "manual"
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
```

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0, < 2.0.0 |
| <a name="requirement_msgraph"></a> [msgraph](#requirement\_msgraph) | >= 0.6.0, < 1.0.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_defender_for_identity"></a> [defender\_for\_identity](#module\_defender\_for\_identity) | ../.. | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_sensor_candidates_to_activate"></a> [sensor\_candidates\_to\_activate](#input\_sensor\_candidates\_to\_activate) | Server ids of sensor candidates to activate. Empty activates none, so the example applies anywhere. | `list(string)` | `[]` | no |
| <a name="input_sensors"></a> [sensors](#input\_sensors) | Settings for existing sensors, keyed by display name. Empty configures none, so the example applies anywhere. | <pre>map(object({<br/>    description                 = optional(string)<br/>    domain_controller_dns_names = optional(list(string))<br/>    delayed_updates             = optional(bool)<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_automatic_windows_auditing"></a> [automatic\_windows\_auditing](#output\_automatic\_windows\_auditing) | Whether automatic Windows auditing is on, as Graph returned it. |
| <a name="output_sensor_candidates_activated"></a> [sensor\_candidates\_activated](#output\_sensor\_candidates\_activated) | The sensor candidates the module activated. |
| <a name="output_sensors"></a> [sensors](#output\_sensors) | Each sensor configured, with its type, version, health and the settings sent. |
<!-- END_TF_DOCS -->
