# check blocks run after every plan and apply and warn, without blocking, when an invariant is
# broken. The hard rules are validations on the inputs and postconditions on the sensor lookups.

# Graph sets automatic auditing and the activation mode with an action, which Terraform does not read
# back, so a change in the portal would go unseen. Each is read on every plan and compared here.
check "automatic_windows_auditing_matches" {
  assert {
    condition     = var.automatic_windows_auditing == null || try(data.msgraph_resource.auto_auditing[0].output.is_automatic, null) == var.automatic_windows_auditing
    error_message = "Automatic Windows auditing is ${try(data.msgraph_resource.auto_auditing[0].output.is_automatic, false) ? "on" : "off"} in the tenant, not ${coalesce(var.automatic_windows_auditing, false) ? "on" : "off"} as configured: it was changed outside Terraform. Apply with -replace=msgraph_resource_action.auto_auditing[0] to set it again."
  }
}

check "sensor_candidate_activation_matches" {
  assert {
    condition     = var.sensor_candidate_activation == null || try(data.msgraph_resource.candidate_activation[0].output.activation_mode, null) == var.sensor_candidate_activation
    error_message = "Sensor candidates activate in ${try(data.msgraph_resource.candidate_activation[0].output.activation_mode, "unknown")} mode in the tenant, not ${coalesce(var.sensor_candidate_activation, "-")} as configured: it was changed outside Terraform. Apply with -replace=msgraph_resource_action.candidate_activation[0] to set it again."
  }
}
