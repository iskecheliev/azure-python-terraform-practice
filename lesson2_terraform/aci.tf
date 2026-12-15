# The identity the container will run as (Azure manages it, no password)
resource "azurerm_user_assigned_identity" "consumer" {
  name                = "id-sb-consumer"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
}

# Lets the identity pull images from our registry
resource "azurerm_role_assignment" "consumer_acr_pull" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.consumer.principal_id
  principal_type       = "ServicePrincipal"
}

# Lets the identity read messages from the orders queue
resource "azurerm_role_assignment" "consumer_sb_receiver" {
  scope                = azurerm_servicebus_queue.orders.id
  role_definition_name = "Azure Service Bus Data Receiver"
  principal_id         = azurerm_user_assigned_identity.consumer.principal_id
  principal_type       = "ServicePrincipal"
}

# # The consumer container, running in Azure Container Instances
# resource "azurerm_container_group" "consumer" {
#   name                = "ci-sb-consumer"
#   resource_group_name = azurerm_resource_group.rg.name
#   location            = azurerm_resource_group.rg.location
#   os_type             = "Linux"
#   ip_address_type     = "None" # blank 1
#   restart_policy      = "Always"

#   # Attach the managed identity to the container group
#   identity {
#     type         = "UserAssigned"
#     identity_ids = [azurerm_user_assigned_identity.consumer.id] # blank 2
#   }

#   # Pull the image from ACR, logged in AS that identity (no password)
#   image_registry_credential {
#     server                    = azurerm_container_registry.acr.login_server # blank 3
#     user_assigned_identity_id = azurerm_user_assigned_identity.consumer.id
#   }

#   container {
#     name   = "consumer"
#     image  = "${azurerm_container_registry.acr.login_server}/sb-consumer:cb2"
#     cpu    = 0.5
#     memory = 0.5

#     environment_variables = {
#       SERVICEBUS_FQDN = "${azurerm_servicebus_namespace.sb.name}.servicebus.windows.net"
#       QUEUE_NAME      = azurerm_servicebus_queue.orders.name
#       AZURE_CLIENT_ID = azurerm_user_assigned_identity.consumer.client_id # blank 4
#     }
#   }
# }
