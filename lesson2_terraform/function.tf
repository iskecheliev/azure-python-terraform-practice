# The identity the function will run as
resource "azurerm_user_assigned_identity" "function" {
  name                = "id-order-function"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
}

# Lets the function read messages from the orders queue
resource "azurerm_role_assignment" "function_sb_receiver" {
  scope                = azurerm_servicebus_queue.orders.id
  role_definition_name = "Azure Service Bus Data Receiver"                    # blank 1: read messages, not send
  principal_id         = azurerm_user_assigned_identity.function.principal_id # blank 2
  principal_type       = "ServicePrincipal"
}

# Lets the function write files to the uploads container
resource "azurerm_role_assignment" "function_uploads" {
  scope                = azurerm_storage_container.uploads.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.function.principal_id # blank 3: same as blank 2
  principal_type       = "ServicePrincipal"
}

# The function app's own storage account
resource "azurerm_storage_account" "function" {
  name                     = "stfunc${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}

# The deployment pipeline will put the code here
resource "azurerm_storage_container" "function_code" {
  name                  = "function-code"
  storage_account_id    = azurerm_storage_account.function.id
  container_access_type = "private"
}
