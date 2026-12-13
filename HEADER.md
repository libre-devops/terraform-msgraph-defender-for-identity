<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform MSGraph Defender for Identity

Microsoft **Defender for Identity settings as code**: automatic Windows auditing, how new sensors
are activated, and each sensor's description, domain controllers and update timing, set through
Microsoft Graph with the [Microsoft/msgraph](https://registry.terraform.io/providers/Microsoft/msgraph/latest)
provider.

[![CI](https://github.com/libre-devops/terraform-msgraph-defender-for-identity/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-msgraph-defender-for-identity/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-msgraph-defender-for-identity?sort=semver&label=release)](https://github.com/libre-devops/terraform-msgraph-defender-for-identity/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-msgraph-defender-for-identity)](./LICENSE)

---

Neither the `azurerm` nor the `azuread` provider reaches Defender for Identity. Graph's v1.0
security API does, under `security/identities`, and this module writes those settings and reads the
sensors back, so a sensor's health and version come out of every plan.

## Usage

```hcl
module "defender_for_identity" {
  source  = "libre-devops/defender-for-identity/msgraph"
  version = "~> 1.0"

  automatic_windows_auditing  = true
  sensor_candidate_activation = "manual"

  sensors = {
    "lon-sensor-01" = {
      description                 = "Standalone sensor, London"
      domain_controller_dns_names = ["dc1.corp.example.com", "dc2.corp.example.com"]
      delayed_updates             = true
    }
    "dc1" = { description = "Unified sensor on DC1" }
  }
}
```

| Input | Portal (Settings, Identities) | Graph |
| ----- | ----------------------------- | ----- |
| `automatic_windows_auditing` | Advanced features: automatic Windows auditing configuration | `PATCH security/identities/settings/autoAuditingConfiguration` |
| `sensor_candidate_activation` | Activation: automatic or manual | `POST security/identities/sensorCandidateActivationConfigurations` |
| `sensor_candidates_to_activate` | Activation: activate a server | `POST security/identities/sensorCandidates/activate` |
| `sensors` | Sensors: a sensor's settings | `PATCH security/identities/sensors/{id}` |

A sensor is named by its display name, as the portal shows it. Sensors come from installing the
agent, or activating a candidate, so the module configures them and never creates or deletes one.

## Left out means left alone

`automatic_windows_auditing` and `sensor_candidate_activation` left null are left as they are in
the tenant, and so is a sensor not named in `sensors`. Graph keeps a sensor's settings as one
object, so the module reads each sensor first and sends its current values for the settings you
leave out: naming a sensor with only a `description` changes only the description.

## What the plan refuses

- a sensor name with no sensor, naming it, before anything is written
- domain controllers on a domain controller sensor, which watches itself
- domain controllers or delayed updates on a version 3 sensor, which Graph lets you describe and
  nothing else
- a sensors entry that sets nothing, and a domain controller name that is not fully qualified
- an activation mode that is not `automated` or `manual`, and a candidate named twice

It warns, without failing, when the activation mode in the tenant no longer matches
`sensor_candidate_activation` (see below).

## Before you use it

- **Destroy leaves the settings.** These are tenant and sensor settings, not objects the module
  owns, so destroying the stack, or removing a sensor from `sensors`, leaves them as last written.
  A sensor candidate once activated stays a sensor.
- **The activation mode is set with an action.** Graph reads it at
  `sensorCandidateActivationConfiguration` and sets it with a POST to a different path, so
  Terraform cannot read it back as drift. A check reads it on every plan and warns when someone
  has changed it in the portal; apply with
  `-replace=module.<name>.msgraph_resource_action.candidate_activation[0]` to set it again.
- **Not yet applied to a real tenant.** The plan-time tests prove what the module sends; they
  cannot prove what Graph accepts. Run the minimal example against a test tenant with Defender for
  Identity first, and open an issue with anything Graph refuses.
- **Permissions:** Microsoft Graph's `SecurityIdentitiesAutoConfig.ReadWrite.All` for automatic
  auditing, and `SecurityIdentitiesSensors.ReadWrite.All` for sensors and activation. A tenant
  without Defender for Identity answers 403 or 404 to all of it.
- **Changes in the portal are overwritten.** The next plan shows a change made by hand to
  automatic auditing or a sensor the module configures, and the apply undoes it.

## Examples

- [`examples/minimal`](./examples/minimal) - automatic Windows auditing turned on, and nothing else.
- [`examples/complete`](./examples/complete) - every setting, with the sensors and candidates given
  as variables, since their names belong to each tenant.

## Developing

Local work needs **PowerShell 7+** and **[`just`](https://github.com/casey/just)**, because the recipes
wrap the [LibreDevOpsHelpers](https://www.powershellgallery.com/packages/LibreDevOpsHelpers)
PowerShell module (the same engine the `libre-devops/terraform-azure` action runs in CI). Install
just with `brew install just`, or `uv tool add rust-just` then `uv run just <recipe>`.

Run `just` to list recipes: `just update-ldo-pwsh` (install or force-update LibreDevOpsHelpers from
PSGallery), `just validate`, `just scan` (Trivy only), `just pwsh-analyze` (PSScriptAnalyzer only),
`just schema-coverage` (every provider argument and block exposed; needs uv), `just plan`,
`just apply`, `just destroy`, `just e2e`, `just test`, and `just docs`. Releasing is also `just`:
`just increment-release [patch|minor|major]` bumps, tags, and publishes a GitHub release, and the
Terraform Registry picks up the tag.

## Security scan exceptions

This module is scanned with [Trivy](https://github.com/aquasecurity/trivy); HIGH and CRITICAL
findings fail the build. Any waiver is a deliberate, reviewed decision, never a way to quiet a
finding that should be fixed. Waivers live in [`.trivyignore.yaml`](./.trivyignore.yaml) (the
machine-applied source of truth, passed to Trivy with `--ignorefile`) and are mirrored in the table
below so the reason is auditable.

| Trivy ID | Resource | Finding | Justification |
|----------|----------|---------|---------------|
| _None_   |          |         |               |

To add an exception: add an entry to `.trivyignore.yaml` (`id`, optional `paths` to scope it, and a
`statement` recording why), then add a matching row here. Both the file and this table are reviewed
in the pull request.

## Reference

The Requirements, Providers, Inputs, Outputs, and Resources below are generated by `terraform-docs`.
