terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.81"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.1"
    }
  }

  # État distant dans Azure Blob Storage, verrouillé pendant chaque exécution.
  # infra.sh fournit le nom du compte de stockage.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
}
