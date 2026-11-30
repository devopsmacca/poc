terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Partial backend config: the storage account details are passed in by the
  # pipeline (terraform init -backend-config=...), so nothing environment
  # specific is hard-coded here.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
  # Subscription, tenant and credentials come from the ARM_* environment
  # variables that the pipeline sets from the Azure service connection.
}
