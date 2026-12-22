# Très petite infrastructure, pour les essais sur l'état : un mot de passe, un volume, une étape lente.
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}

variable "version_donnees" {
  type    = string
  default = "1"
}

resource "random_password" "base" {
  length  = 24
  special = false
}

resource "docker_volume" "petit" {
  name = "banc-tofu-petit"
}

resource "terraform_data" "lent" {
  input            = var.version_donnees
  triggers_replace = var.version_donnees
  provisioner "local-exec" {
    command = "sleep 5"
  }
}
