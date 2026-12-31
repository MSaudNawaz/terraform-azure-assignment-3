resource "azurerm_virtual_network" "lab" {
  name                = "vnet-lab"
  location            = local.region
  resource_group_name = local.group
  address_space       = ["10.40.0.0/16"]
}
resource "azurerm_subnet" "compute" {
  name                 = "compute"
  resource_group_name  = local.group
  virtual_network_name = azurerm_virtual_network.lab.name
  address_prefixes     = ["10.40.1.0/24"]
}
resource "azurerm_subnet" "database" {
  name                 = "database"
  resource_group_name  = local.group
  virtual_network_name = azurerm_virtual_network.lab.name
  address_prefixes     = ["10.40.2.0/24"]
  delegation {
    name = "mysql"
    service_delegation {
      name    = "Microsoft.DBforMySQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}
resource "azurerm_private_dns_zone" "db" {
  name                = "lab${var.suffix}.mysql.database.azure.com"
  resource_group_name = local.group
}
resource "azurerm_private_dns_zone_virtual_network_link" "db" {
  name                  = "mysql-vnet-link"
  resource_group_name   = local.group
  private_dns_zone_name = azurerm_private_dns_zone.db.name
  virtual_network_id    = azurerm_virtual_network.lab.id
}
