locals {
  sensor_ids = { for k, s in var.sensors : k => try(tostring(data.msgraph_resource.sensor[k].output.id), "") }

  # The sensor's current settings, with what was given laid over them. A current value Graph does
  # not return is left out rather than sent as null.
  sensor_settings = {
    for k, s in var.sensors : k => {
      for sk, sv in {
        description                = s.description != null ? s.description : try(data.msgraph_resource.sensor[k].output.settings.description, null)
        domainControllerDnsNames   = s.domain_controller_dns_names != null ? s.domain_controller_dns_names : try(data.msgraph_resource.sensor[k].output.settings.domainControllerDnsNames, null)
        isDelayedDeploymentEnabled = s.delayed_updates != null ? s.delayed_updates : try(data.msgraph_resource.sensor[k].output.settings.isDelayedDeploymentEnabled, null)
      } : sk => sv if sv != null
    }
  }
}
