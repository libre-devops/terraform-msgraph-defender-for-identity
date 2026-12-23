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
applied: run it in a test tenant. Needs Microsoft Graph's `SecurityIdentitiesAutoConfig.Read.All`,
`SecurityIdentitiesAutoConfig.ReadWrite.All` and `SecurityIdentitiesSensors.ReadWrite.All`.

To see how it behaves:

1. Apply it, and plan again: no changes.
2. Apply with `-var=automatic_windows_auditing=false -var=sensor_candidate_activation=automated`: both
   settings change.
3. Set the activation mode back to manual in the portal, and plan with the same two variables: the
   plan warns that it was changed outside Terraform.
4. Apply with `-replace=module.defender_for_identity.msgraph_resource_action.candidate_activation[0]`
   and the same variables: the mode is automated again.
5. Apply with no variables to go back to the cautious defaults.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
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
| <a name="input_automatic_windows_auditing"></a> [automatic\_windows\_auditing](#input\_automatic\_windows\_auditing) | Whether Defender for Identity sets the Windows audit policies its sensors need. | `bool` | `true` | no |
| <a name="input_sensor_candidate_activation"></a> [sensor\_candidate\_activation](#input\_sensor\_candidate\_activation) | How servers that can run a sensor become sensors: automated or manual. | `string` | `"manual"` | no |
| <a name="input_sensor_candidates_to_activate"></a> [sensor\_candidates\_to\_activate](#input\_sensor\_candidates\_to\_activate) | Server ids of sensor candidates to activate. Empty activates none, so the example applies anywhere. | `list(string)` | `[]` | no |
| <a name="input_sensors"></a> [sensors](#input\_sensors) | Settings for existing sensors, keyed by display name. Empty configures none, so the example applies anywhere. | <pre>map(object({<br/>    description                 = optional(string)<br/>    domain_controller_dns_names = optional(list(string))<br/>    delayed_updates             = optional(bool)<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_automatic_windows_auditing"></a> [automatic\_windows\_auditing](#output\_automatic\_windows\_auditing) | Whether automatic Windows auditing is on, as Graph returned it. |
| <a name="output_sensor_candidate_activation"></a> [sensor\_candidate\_activation](#output\_sensor\_candidate\_activation) | How sensor candidates activate, as Graph returned it. |
| <a name="output_sensor_candidates_activated"></a> [sensor\_candidates\_activated](#output\_sensor\_candidates\_activated) | The sensor candidates the module activated. |
| <a name="output_sensors"></a> [sensors](#output\_sensors) | Each sensor configured, with its type, version, health and the settings sent. |
<!-- END_TF_DOCS -->
