resource "hcloud_ssh_key" "admin" {
  name       = "${var.nom}-admin"
  public_key = var.cle_ssh_publique
}

# Seul SSH est ouvert, et à une seule adresse. L'API se joint par un tunnel SSH.
resource "hcloud_firewall" "machine" {
  name = "${var.nom}-pare-feu"
  rule {
    description = "SSH depuis l'adresse d'administration"
    direction   = "in"
    protocol    = "tcp"
    port        = "22"
    source_ips  = [var.adresse_admin]
  }
}

# Le disque des données vit plus longtemps que la machine.
# delete_protection protège des gestes dans la console, pas d'OpenTofu : le fournisseur lève ce verrou lui-même.
resource "hcloud_volume" "donnees" {
  name              = "${var.nom}-donnees"
  size              = 10
  location          = var.lieu
  format            = "ext4"
  delete_protection = true

  lifecycle {
    # OpenTofu oublie le disque au lieu de l'effacer, même si ce bloc est renommé ou supprimé.
    destroy = false
  }
}

resource "hcloud_server" "api" {
  name         = "${var.nom}-api"
  server_type  = var.type_machine
  image        = "ubuntu-24.04"
  location     = var.lieu
  ssh_keys     = [hcloud_ssh_key.admin.id]
  firewall_ids = [hcloud_firewall.machine.id]
  user_data    = local.premier_demarrage

  public_net {
    ipv4_enabled = true
    ipv6_enabled = true
  }
}

resource "hcloud_volume_attachment" "donnees" {
  volume_id = hcloud_volume.donnees.id
  server_id = hcloud_server.api.id
  automount = false
}

locals {
  # Ce que la machine exécute à son premier démarrage (cloud-init).
  premier_demarrage = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    app_py     = filebase64("${path.module}/../app/app.py")
    dockerfile = filebase64("${path.module}/../app/Dockerfile")
    compose    = filebase64("${path.module}/compose.yaml")
    demarrer   = filebase64("${path.module}/demarrer.sh")
    disque     = hcloud_volume.donnees.linux_device
  })
}
