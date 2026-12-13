# check blocks run after every plan and apply and warn, without blocking, when an invariant is
# broken. The hard rules are validations on the inputs and postconditions on the sensor lookups.

# Graph sets the activation mode with an action, which Terraform does not read back, so a change in
# the portal would go unseen. This reads the mode on every plan and warns when it has moved.
check "sensor_candidate_activation_matches" {
  data "msgraph_resource" "candidate_activation" {
    url         = "security/identities/sensorCandidateActivationConfiguration"
    api_version = var.api_version

    response_export_values = {
      activation_mode = "activationMode"
    }
  }

  assert {
    condition     = var.sensor_candidate_activation == null || try(data.msgraph_resource.candidate_activation.output.activation_mode, var.sensor_candidate_activation) == var.sensor_candidate_activation
    error_message = "Sensor candidates now activate ${try(data.msgraph_resource.candidate_activation.output.activation_mode, "unknown")}, not ${coalesce(var.sensor_candidate_activation, "-")} as configured: it was changed outside Terraform. Apply with -replace=msgraph_resource_action.candidate_activation[0] to set it again."
  }
}
