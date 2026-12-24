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
| `automatic_windows_auditing` | Advanced features: automatic Windows auditing configuration | `POST security/identities/settings/autoAuditingConfiguration` |
| `sensor_candidate_activation` | Activation: automatic or manual | `POST security/identities/sensorCandidateActivationConfiguration` |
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

It warns, without failing, when automatic auditing or the activation mode in the tenant no longer
matches what is configured (see below).

## Before you use it

- **Destroy leaves the settings.** These are tenant and sensor settings, not objects the module
  owns, so destroying the stack, or removing a sensor from `sensors`, leaves them as last written.
  A sensor candidate once activated stays a sensor.
- **A change made in the portal to automatic auditing or the activation mode is reported, not
  undone.** Graph sets both with an action, which Terraform does not read back. The module reads them
  on every plan and warns when they no longer match. To set one again, apply with
  `-replace=module.<name>.msgraph_resource_action.auto_auditing[0]` or
  `-replace=module.<name>.msgraph_resource_action.candidate_activation[0]`. A change made to a sensor
  shows in the next plan, and the apply undoes it.
- **Permissions:** Microsoft Graph's `SecurityIdentitiesAutoConfig.Read.All` and
  `SecurityIdentitiesAutoConfig.ReadWrite.All` for automatic auditing, and
  `SecurityIdentitiesSensors.ReadWrite.All` for sensors and activation. The first pair is needed
  together: with only the write permission, reading the setting answers 403. A tenant without Defender
  for Identity answers 403 or 404 to all of it.
- **Sensor settings and activating a server are not yet proven on a real tenant.** Both need a domain
  controller with a sensor. The two tenant settings are: set, changed, changed outside Terraform and
  set again, with a clean plan after each.

## Faults in the Graph API

Found on a live tenant in December 2026. The module works round all three.

| What Graph does | What you see | What the module does |
| --------------- | ------------ | -------------------- |
| Takes only `POST` for both tenant settings | `PATCH` and `PUT` answer 405 | Sends a `POST` |
| Refuses a body that names its own `@odata.type` | 400, `An item with the same key has already been added` | Sends only the setting |
| Has no `sensorCandidateActivationConfigurations`, the address its reference gives for setting the mode | 400, `Resource not found for the segment` | Posts to `sensorCandidateActivationConfiguration`, where the mode is read |

## Examples

- [`examples/minimal`](./examples/minimal) - automatic Windows auditing turned on, and nothing else.
- [`examples/complete`](./examples/complete) - every setting, with the sensors and candidates given
  as variables, since their names belong to each tenant.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `defender_for_identity_auto_auditing_on` | `msgraph_resource_action` | Set `isAutomatic` to true (`automatic_windows_auditing` in the Libre DevOps module), so that version 3 sensors turn on the Windows auditing that Defender for Identity detects attacks with. Ignore this if you set the audit policies yourself, as version 2 sensors need. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.

## Developing

Local work needs **PowerShell 7+** and **[`just`](https://github.com/casey/just)**, because the recipes
wrap the [LibreDevOpsHelpers](https://www.powershellgallery.com/packages/LibreDevOpsHelpers)
PowerShell module (the same engine the `libre-devops/terraform-azure` action runs in CI). Install
just with `brew install just`, or `uv tool add rust-just` then `uv run just <recipe>`.

Run `just` to list recipes: `just update-ldo-pwsh` (install or force-update LibreDevOpsHelpers from
PSGallery), `just validate`, `just scan` (Trivy only), `just pwsh-analyze` (PSScriptAnalyzer only),
`just schema-coverage` (every provider argument and block exposed; needs uv), `just plan`,
`just apply`, `just destroy`, `just e2e`, `just test`, `just policy` (the Terraform policies and
their tests; needs tfpolicy), and `just docs`. Releasing is also `just`:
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
