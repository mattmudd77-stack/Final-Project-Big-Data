terraform {
  required_version = ">= 1.6"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
    random  = { source = "hashicorp/random", version = "~> 3.6" }
  }
}
provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
variable "subscription_id" { type = string }
variable "location" {
  type    = string
  default = "eastus"
}
variable "sku_name" {
  type    = string
  default = "F1"
}
variable "game_secret" {
  type      = string
  sensitive = true
}
resource "random_id" "suffix" { byte_length = 4 }
resource "azurerm_resource_group" "game" {
  name     = "musillion-${random_id.suffix.hex}"
  location = var.location
}
resource "azurerm_service_plan" "game" {
  name                = "musillion-plan"
  resource_group_name = azurerm_resource_group.game.name
  location            = azurerm_resource_group.game.location
  os_type             = "Linux"
  sku_name            = var.sku_name
}
resource "azurerm_linux_web_app" "game" {
  name                = "musillion-${random_id.suffix.hex}"
  resource_group_name = azurerm_resource_group.game.name
  location            = azurerm_resource_group.game.location
  service_plan_id     = azurerm_service_plan.game.id
  https_only          = true
  site_config {
    always_on        = var.sku_name != "F1"
    app_command_line = "npm start"
    application_stack { node_version = "22-lts" }
  }
  app_settings = {
    GAME_SECRET                    = var.game_secret
    SCM_DO_BUILD_DURING_DEPLOYMENT = "true"
    NEXT_TELEMETRY_DISABLED        = "1"
  }
  # Azure builds the source ZIP on Linux, avoiding macOS-native dependencies.
  zip_deploy_file = "${path.module}/../../build/musillion.zip"
}
output "url" { value = "https://${azurerm_linux_web_app.game.default_hostname}" }
output "resource_group" { value = azurerm_resource_group.game.name }
output "app_name" { value = azurerm_linux_web_app.game.name }
