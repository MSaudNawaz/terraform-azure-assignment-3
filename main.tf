variable "location" {
  type        = string
  description = "A region allowed by the student subscription."
}
variable "suffix" {
  type = string
  validation {
    condition     = can(regex("^[a-z0-9]{8}$", var.suffix))
    error_message = "Use eight lowercase letters or digits."
  }
}
variable "mysql_password" {
  type      = string
  sensitive = true
}
variable "vm_size" {
  type    = string
  default = "Standard_B1s"
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-terraform-lab-${var.suffix}"
  location = var.location
  tags     = { Project = "Terraform Practice" }
}
locals {
  group  = azurerm_resource_group.lab.name
  region = azurerm_resource_group.lab.location
}

# A Linux VM with SSH key authentication and no public IP.
resource "azurerm_network_interface" "vm" {
  name                = "nic-lab"
  location            = local.region
  resource_group_name = local.group
  ip_configuration {
    name                          = "private"
    subnet_id                     = azurerm_subnet.compute.id
    private_ip_address_allocation = "Dynamic"
  }
}
resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-terraform-lab"
  location              = local.region
  resource_group_name   = local.group
  size                  = var.vm_size
  admin_username        = "labadmin"
  network_interface_ids = [azurerm_network_interface.vm.id]
  admin_ssh_key {
    username   = "labadmin"
    public_key = file(pathexpand("~/.ssh/terraform-lab.pub"))
  }
  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

# Managed MySQL on a separate subnet.
resource "azurerm_mysql_flexible_server" "db" {
  name                   = "mysql-lab-${var.suffix}"
  resource_group_name    = local.group
  location               = local.region
  administrator_login    = "labadmin"
  administrator_password = var.mysql_password
  sku_name               = "B_Standard_B1ms"
  version                = "8.0.21"
  delegated_subnet_id    = azurerm_subnet.database.id
  private_dns_zone_id    = azurerm_private_dns_zone.db.id
  depends_on             = [azurerm_private_dns_zone_virtual_network_link.db]
}

# Private object storage.
resource "azurerm_storage_account" "lab" {
  name                            = "stlab${var.suffix}"
  location                        = local.region
  resource_group_name             = local.group
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  allow_nested_items_to_be_public = false
}
resource "azurerm_storage_container" "files" {
  name                  = "lab-files"
  storage_account_id    = azurerm_storage_account.lab.id
  container_access_type = "private"
}
output "lab_resources" {
  value = {
    group           = local.group
    virtual_machine = azurerm_linux_virtual_machine.vm.name
    mysql_server    = azurerm_mysql_flexible_server.db.name
    storage_account = azurerm_storage_account.lab.name
    container       = azurerm_storage_container.files.name
  }
}
