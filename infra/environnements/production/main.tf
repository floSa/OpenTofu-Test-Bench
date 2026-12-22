terraform {
  required_version = ">= 1.13.0, < 2.0.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
  }
}

provider "docker" {}

module "service" {
  source  = "../../modules/service-ia"
  nom     = "banc-tofu-production"
  modele  = "faux-modele-1"
  port    = 18202
  memoire = 512
}

output "adresse" {
  value = module.service.adresse
}
