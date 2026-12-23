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
