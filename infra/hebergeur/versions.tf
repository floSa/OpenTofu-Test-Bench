terraform {
  required_version = ">= 1.13.0, < 2.0.0"
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "1.72.0"
    }
  }
}

# La clé d'accès se lit dans la variable d'environnement HCLOUD_TOKEN : jamais dans un fichier.
provider "hcloud" {}
