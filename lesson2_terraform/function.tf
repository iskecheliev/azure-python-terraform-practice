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
# Lets the function use its own storage account
resource "azurerm_role_assignment" "function_storage" {
  scope                = azurerm_storage_account.function.id
  role_definition_name = "Storage Blob Data Owner" # blank 1: the role you just allowed
  principal_id         = azurerm_user_assigned_identity.function.principal_id
  principal_type       = "ServicePrincipal"
}

# The hosting plan: FC1 = Flex Consumption
resource "azurerm_service_plan" "function" {
  name                = "asp-tfpractice-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  os_type             = "Linux"
  sku_name            = "FC1"
}

# The function app
resource "azurerm_function_app_flex_consumption" "orders" {
  name                = "func-tfpractice-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  service_plan_id     = azurerm_service_plan.function.id

  runtime_name                                   = "python"
  runtime_version                                = "3.14"
  instance_memory_in_mb                          = 2048
  maximum_instance_count                         = 40
  https_only                                     = true
  webdeploy_publish_basic_authentication_enabled = false

  # Where the code package is stored
  storage_container_type            = "blobContainer"
  storage_container_endpoint        = "${azurerm_storage_account.function.primary_blob_endpoint}${azurerm_storage_container.function_code.name}"
  storage_authentication_type       = "UserAssignedIdentity"
  storage_user_assigned_identity_id = azurerm_user_assigned_identity.function.id

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.function.id] # blank 2: attach the identity
  }

  site_config {}

  app_settings = {
    # The function app's own storage
    AzureWebJobsStorage__accountName = azurerm_storage_account.function.name
    AzureWebJobsStorage__credential  = "managedidentity"
    AzureWebJobsStorage__clientId    = azurerm_user_assigned_identity.function.client_id

    # connection="OrdersServiceBus" in function_app.py
    OrdersServiceBus__fullyQualifiedNamespace = "${azurerm_servicebus_namespace.sb.name}.servicebus.windows.net"
    OrdersServiceBus__credential              = "managedidentity"
    OrdersServiceBus__clientId                = azurerm_user_assigned_identity.function.client_id # blank 3: log in

    # connection="OrdersStorage" in function_app.py
    OrdersStorage__blobServiceUri = azurerm_storage_account.st.primary_blob_endpoint
    OrdersStorage__credential     = "managedidentity"
    OrdersStorage__clientId       = azurerm_user_assigned_identity.function.client_id
  }

  # Create the role first, then the app
  depends_on = [azurerm_role_assignment.function_storage]
}
