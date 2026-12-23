# The Container Apps "environment": a shared boundary (network + logs) that apps live in.
# Like a small managed Kubernetes cluster. The consumption plan has no fixed cost.
resource "azurerm_container_app_environment" "env" {
  name                = "cae-tfpractice-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

# The consumer app inside that environment
resource "azurerm_container_app" "consumer" {
  name                         = "ca-sb-consumer"
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.rg.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  # Attach the same managed identity as in ACI
  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.consumer.id] # blank 1: same as in aci.tf
  }

  # Pull from ACR, logged in as that identity (no password)
  registry {
    server   = azurerm_container_registry.acr.login_server # blank 2: the registry's address, same as in aci.tf
    identity = azurerm_user_assigned_identity.consumer.id
  }

  template {
    revision_suffix = "v3" # blank 1: a new name (think of Q3)
    min_replicas    = 0    # blank 2: nothing runs while the queue is empty
    max_replicas    = 3    # never more than 3 copies

    custom_scale_rule {
      name             = "orders-queue"
      custom_rule_type = "azure-servicebus"                         # KEDA's name for this kind of check
      identity_id      = azurerm_user_assigned_identity.consumer.id # KEDA logs in as this identity

      metadata = {
        namespace    = azurerm_servicebus_namespace.sb.name
        queueName    = azurerm_servicebus_queue.orders.name
        messageCount = "5" # one replica per 5 waiting messages
      }
    }

    container {
      name   = "consumer"
      image  = "${azurerm_container_registry.acr.login_server}/sb-consumer:cb2"
      cpu    = 0.25    # Container Apps allows fixed pairs: 0.25 CPU goes with 0.5Gi
      memory = "0.5Gi" # a string with a unit here (ACI used a plain number)

      # In Container Apps every variable is its own env { } block (ACI used one map)
      env {
        name  = "SERVICEBUS_FQDN"
        value = "${azurerm_servicebus_namespace.sb.name}.servicebus.windows.net"
      }
      env {
        name  = "QUEUE_NAME"
        value = azurerm_servicebus_queue.orders.name
      }
      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.consumer.client_id # blank 3: which of the identity's IDs is for LOGGING IN? Same as in aci.tf
      }
    }
  }
}
