<!--
  Header for the minimal example README. Edit this file, then run `just docs`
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

# Minimal example

The smallest valid call: automatic Windows auditing turned on, the setting Microsoft recommends, so
Defender for Identity's sensors configure the audit policies they need on the domain controllers.
It names no sensors, so it applies to any tenant with Defender for Identity. Destroying it leaves
the setting as applied. Needs Microsoft Graph's `SecurityIdentitiesAutoConfig.Read.All` and
`SecurityIdentitiesAutoConfig.ReadWrite.All`.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
module "defender_for_identity" {
  source = "../.."

  # The smallest valid call: one tenant setting. Microsoft recommends automatic Windows auditing,
  # and it needs no sensor names, so the example applies to any tenant with Defender for Identity.
  automatic_windows_auditing = true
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

No inputs.

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_automatic_windows_auditing"></a> [automatic\_windows\_auditing](#output\_automatic\_windows\_auditing) | Whether automatic Windows auditing is on, as Graph returned it. |
<!-- END_TF_DOCS -->
