# Plan-time tests with a mocked msgraph provider: no cloud, no credentials. The sensor lookup is
# overridden with what Graph returns for a sensor, so the tests pin what the module sends: only the
# settings asked for, a sensor's current settings kept, and the plan refusing what a sensor's type or
# version cannot take.

mock_provider "msgraph" {}

override_data {
  target = data.msgraph_resource.sensor
  values = {
    output = {
      id                = "d31dd827-92cd-4cd6-b269-c151a0eec55d"
      sensor_type       = "domainControllerStandalone"
      version           = "2.250.18972.18405"
      health_status     = "healthy"
      deployment_status = "upToDate"
      settings = {
        description                = "Standalone sensor in the London site"
        domainControllerDnsNames   = ["dc1.corp.example.com", "dc2.corp.example.com"]
        isDelayedDeploymentEnabled = false
      }
    }
  }
}

# Both tenant settings as Graph returns them. They are read after they are set, so the runs that set
# one apply, with the mocked provider, and give the value read back where it is not this one.
override_data {
  target = data.msgraph_resource.auto_auditing
  values = { output = { is_automatic = true } }
}

override_data {
  target = data.msgraph_resource.candidate_activation
  values = { output = { activation_mode = "manual" } }
}

run "nothing_by_default" {
  command = plan

  assert {
    condition     = length(msgraph_update_resource.sensor) + length(msgraph_resource_action.auto_auditing) + length(msgraph_resource_action.candidate_activation) + length(msgraph_resource_action.activate_candidate) + length(data.msgraph_resource.auto_auditing) + length(data.msgraph_resource.candidate_activation) == 0
    error_message = "With nothing set, nothing should be read or written."
  }
}

run "automatic_auditing_on" {
  command = apply

  variables {
    automatic_windows_auditing = true
  }

  assert {
    condition     = msgraph_resource_action.auto_auditing[0].resource_url == "security/identities/settings" && msgraph_resource_action.auto_auditing[0].action == "autoAuditingConfiguration" && msgraph_resource_action.auto_auditing[0].method == "POST"
    error_message = "Automatic auditing should be set with a POST to the address it is read from."
  }

  assert {
    condition     = msgraph_resource_action.auto_auditing[0].body == { isAutomatic = true }
    error_message = "Only the setting should be sent: Graph refuses a body that names its own type."
  }

  assert {
    condition     = length(data.msgraph_resource.candidate_activation) == 0
    error_message = "The activation mode should not be read when the module does not manage it: that needs another permission."
  }
}

run "automatic_auditing_off" {
  command = apply

  override_data {
    target = data.msgraph_resource.auto_auditing
    values = { output = { is_automatic = false } }
  }

  variables {
    automatic_windows_auditing = false
  }

  assert {
    condition     = msgraph_resource_action.auto_auditing[0].body.isAutomatic == false
    error_message = "false should turn automatic auditing off, not leave it alone."
  }
}

run "a_change_in_the_portal_warns" {
  command = apply

  variables {
    automatic_windows_auditing  = true
    sensor_candidate_activation = "manual"
  }

  override_data {
    target = data.msgraph_resource.auto_auditing
    values = { output = { is_automatic = false } }
  }

  override_data {
    target = data.msgraph_resource.candidate_activation
    values = { output = { activation_mode = "automated" } }
  }

  expect_failures = [check.automatic_windows_auditing_matches, check.sensor_candidate_activation_matches]
}

run "the_settings_as_read_are_reported" {
  command = apply

  variables {
    automatic_windows_auditing  = true
    sensor_candidate_activation = "manual"
  }

  assert {
    condition     = output.automatic_windows_auditing == true && output.sensor_candidate_activation == "manual"
    error_message = "The outputs should report both settings as the tenant holds them."
  }
}

run "candidates_activate_automatically" {
  command = apply

  override_data {
    target = data.msgraph_resource.candidate_activation
    values = { output = { activation_mode = "automated" } }
  }

  variables {
    sensor_candidate_activation = "automated"
  }

  assert {
    condition     = msgraph_resource_action.candidate_activation[0].resource_url == "security/identities" && msgraph_resource_action.candidate_activation[0].action == "sensorCandidateActivationConfiguration" && msgraph_resource_action.candidate_activation[0].method == "POST"
    error_message = "The mode should be set with a POST to the address it is read from."
  }

  assert {
    condition     = msgraph_resource_action.candidate_activation[0].body == { activationMode = "automated" }
    error_message = "Only the mode given should be sent: Graph refuses a body that names its own type."
  }
}

run "named_candidates_are_activated_once_each" {
  command = apply

  variables {
    sensor_candidate_activation   = "manual"
    sensor_candidates_to_activate = ["c0633ebb-8cfb-f17a-0b9e-83aa661f53a3", "a1b2c3d4-0000-0000-0000-000000000001"]
  }

  assert {
    condition     = length(msgraph_resource_action.activate_candidate) == 2 && msgraph_resource_action.activate_candidate["c0633ebb-8cfb-f17a-0b9e-83aa661f53a3"].body.serverIds == ["c0633ebb-8cfb-f17a-0b9e-83aa661f53a3"]
    error_message = "Each candidate should be activated by its own action, naming only itself."
  }

  assert {
    condition     = msgraph_resource_action.activate_candidate["c0633ebb-8cfb-f17a-0b9e-83aa661f53a3"].resource_url == "security/identities/sensorCandidates" && msgraph_resource_action.activate_candidate["c0633ebb-8cfb-f17a-0b9e-83aa661f53a3"].action == "activate"
    error_message = "Candidates should be activated through sensorCandidates/activate."
  }
}

run "a_sensor_keeps_the_settings_not_given" {
  command = plan

  variables {
    sensors = {
      "lon-sensor-01" = { description = "Standalone sensor, London, watches DC1 and DC2" }
    }
  }

  assert {
    condition     = msgraph_update_resource.sensor["lon-sensor-01"].url == "security/identities/sensors/d31dd827-92cd-4cd6-b269-c151a0eec55d"
    error_message = "The sensor should be updated by the id its name resolved to."
  }

  assert {
    condition     = msgraph_update_resource.sensor["lon-sensor-01"].body.settings.description == "Standalone sensor, London, watches DC1 and DC2"
    error_message = "The description given should be sent."
  }

  assert {
    condition     = msgraph_update_resource.sensor["lon-sensor-01"].body.settings.domainControllerDnsNames == tolist(["dc1.corp.example.com", "dc2.corp.example.com"]) && msgraph_update_resource.sensor["lon-sensor-01"].body.settings.isDelayedDeploymentEnabled == false
    error_message = "The settings not given should be sent as the sensor has them, so they are kept."
  }

  assert {
    condition     = output.sensors["lon-sensor-01"].sensor_type == "domainControllerStandalone" && output.sensors["lon-sensor-01"].health_status == "healthy"
    error_message = "The sensors output should report the sensor's type and health."
  }
}

run "a_standalone_sensor_takes_domain_controllers_and_delayed_updates" {
  command = plan

  variables {
    sensors = {
      "lon-sensor-01" = { domain_controller_dns_names = ["dc3.corp.example.com"], delayed_updates = true }
    }
  }

  assert {
    condition     = msgraph_update_resource.sensor["lon-sensor-01"].body.settings.domainControllerDnsNames == tolist(["dc3.corp.example.com"]) && msgraph_update_resource.sensor["lon-sensor-01"].body.settings.isDelayedDeploymentEnabled == true
    error_message = "The domain controllers and delayed updates given should replace the sensor's."
  }
}

run "a_domain_controller_sensor_refuses_domain_controllers" {
  command = plan

  variables {
    sensors = {
      "dc1" = { domain_controller_dns_names = ["dc2.corp.example.com"] }
    }
  }

  override_data {
    target = data.msgraph_resource.sensor["dc1"]
    values = {
      output = { id = "11111111-0000-0000-0000-000000000001", sensor_type = "domainControllerIntegrated", version = "2.250.18972.18405", settings = {} }
    }
  }

  expect_failures = [data.msgraph_resource.sensor]
}

run "a_version_3_sensor_refuses_delayed_updates" {
  command = plan

  variables {
    sensors = {
      "dc1" = { delayed_updates = true }
    }
  }

  override_data {
    target = data.msgraph_resource.sensor["dc1"]
    values = {
      output = { id = "11111111-0000-0000-0000-000000000001", sensor_type = "domainControllerIntegrated", version = "3.1.0.0", settings = {} }
    }
  }

  expect_failures = [data.msgraph_resource.sensor]
}

run "a_version_3_sensor_takes_a_description" {
  command = plan

  variables {
    sensors = {
      "dc1" = { description = "Unified sensor on DC1" }
    }
  }

  override_data {
    target = data.msgraph_resource.sensor["dc1"]
    values = {
      output = { id = "11111111-0000-0000-0000-000000000001", sensor_type = "domainControllerIntegrated", version = "3.1.0.0", settings = { description = "" } }
    }
  }

  assert {
    condition     = msgraph_update_resource.sensor["dc1"].body.settings == { description = "Unified sensor on DC1" }
    error_message = "A version 3 sensor should get its description and nothing it did not have."
  }
}

run "an_unknown_sensor_fails_the_plan" {
  command = plan

  variables {
    sensors = {
      "no-such-sensor" = { description = "x" }
    }
  }

  override_data {
    target = data.msgraph_resource.sensor["no-such-sensor"]
    values = {
      output = { id = null }
    }
  }

  expect_failures = [data.msgraph_resource.sensor]
}

run "bad_activation_mode_fails" {
  command = plan
  variables {
    sensor_candidate_activation = "auto"
  }
  expect_failures = [var.sensor_candidate_activation]
}

run "repeated_candidate_fails" {
  command = plan
  variables {
    sensor_candidates_to_activate = ["c0633ebb-8cfb-f17a-0b9e-83aa661f53a3", "c0633ebb-8cfb-f17a-0b9e-83aa661f53a3"]
  }
  expect_failures = [var.sensor_candidates_to_activate]
}

run "empty_sensor_entry_fails" {
  command = plan
  variables {
    sensors = { "lon-sensor-01" = {} }
  }
  expect_failures = [var.sensors]
}

run "short_domain_controller_name_fails" {
  command = plan
  variables {
    sensors = { "lon-sensor-01" = { domain_controller_dns_names = ["dc1"] } }
  }
  expect_failures = [var.sensors]
}
