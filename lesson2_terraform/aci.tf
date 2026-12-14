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
