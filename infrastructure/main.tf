# We strongly recommend using the required_providers block to set the
# Azure Provider source and version being used
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=5.0.0"
    }
  }
}

# Configure the Microsoft Azure Provider
provider "azurerm" {
  features {}
}

# Create a resource group
resource "azurerm_resource_group" "example" {
  name     = "sentinel-rg"
  location = "Spain Central"
}

# Create a virtual network within the resource group
resource "azurerm_virtual_network" "example" {
  name                = "sentinel-vnet"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location
  address_space       = ["10.0.0.0/16"]
}

resource "azurerm_subnet" "cp"{
  name                 = "sentinel-subnet"
  resource_group_name  = azurerm_resource_group.example.name
  virtual_network_name = azurerm_virtual_network.example.name
  address_prefixes     = ["10.0.1.0/24"]
}


resource "azurerm_public_ip" "cp" {
  name                = "sentinel-cp-ip"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "worker1" {
  name                = "sentinel-worker1-ip"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_security_group" "cp" {
  name                = "sentinel-cp-nsg"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}


resource "azurerm_network_interface" "cp" {
  name                = "sentinel-cp-nic"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.cp.id
    private_ip_address_allocation = "Dynamic"
#   private_ip_address            = "10.0.1.4"
    public_ip_address_id          = azurerm_public_ip.cp.id
  }
}

resource "azurerm_network_interface" "worker1" {
  name                = "sentinel-worker1-nic"
  resource_group_name = azurerm_resource_group.example.name
  location            = azurerm_resource_group.example.location

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.cp.id
    private_ip_address_allocation = "Dynamic"
#   private_ip_address            = "10.0.1.4"
    public_ip_address_id          = azurerm_public_ip.worker1.id
  }
}

resource "azurerm_network_interface_security_group_association" "cp" {
  network_interface_id     = azurerm_network_interface.cp.id
  network_security_group_id = azurerm_network_security_group.cp.id
}

resource "azurerm_network_interface_security_group_association" "worker1" {
  network_interface_id     = azurerm_network_interface.worker1.id
  network_security_group_id = azurerm_network_security_group.cp.id
}