# Private container registry: stores your images in Azure
resource "azurerm_container_registry" "acr" {
  name                = "acrtfpractice${random_string.suffix.result}" # letters and digits only, globally unique
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "Basic" # the cheapest tier
  admin_enabled       = false   # no shared username/password
}
