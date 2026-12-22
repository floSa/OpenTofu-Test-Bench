# Fournisseur simulé : aucun appel à Hetzner, aucun compte.
mock_provider "hcloud" {
  mock_resource "hcloud_server" {
    defaults = {
      id           = "1001"
      ipv4_address = "203.0.113.10"
    }
  }
  mock_resource "hcloud_volume" {
    defaults = {
      id           = "2001"
      linux_device = "/dev/disk/by-id/scsi-0HC_Volume_2001"
    }
  }
  mock_resource "hcloud_firewall" {
    defaults = { id = "3001" }
  }
  mock_resource "hcloud_ssh_key" {
    defaults = { id = "4001" }
  }
}

variables {
  adresse_admin    = "203.0.113.7/32"
  cle_ssh_publique = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIexemplefactice essai"
}

run "pare_feu_ferme" {
  command = plan
  assert {
    condition     = length(hcloud_firewall.machine.rule) == 1 && one(hcloud_firewall.machine.rule).port == "22"
    error_message = "Un seul port doit être ouvert : SSH."
  }
  assert {
    condition     = one(hcloud_firewall.machine.rule).source_ips == toset(["203.0.113.7/32"])
    error_message = "SSH doit être réservé à l'adresse d'administration."
  }
}

run "donnees_protegees" {
  command = plan
  assert {
    condition     = hcloud_volume.donnees.delete_protection
    error_message = "Le disque des données doit être protégé contre la suppression."
  }
}

run "premier_demarrage" {
  command = apply # avec le fournisseur simulé : rien n'est créé
  assert {
    condition     = length(hcloud_server.api.user_data) < 32768
    error_message = "Hetzner refuse un cloud-init de plus de 32 Kio."
  }
  assert {
    condition     = strcontains(local.premier_demarrage, "/dev/disk/by-id/scsi-0HC_Volume_2001")
    error_message = "Le disque des données n'est pas transmis à la machine."
  }
  assert {
    condition     = output.tunnel == "ssh -N -L 18200:127.0.0.1:8000 root@203.0.113.10"
    error_message = "La commande du tunnel est fausse."
  }
}

run "refuse_tout_internet" {
  command = plan
  variables { adresse_admin = "0.0.0.0/0" }
  expect_failures = [var.adresse_admin]
}

run "refuse_hors_europe" {
  command = plan
  variables { lieu = "ash" }
  expect_failures = [var.lieu]
}

run "refuse_grosse_machine" {
  command = plan
  variables { type_machine = "cpx62" }
  expect_failures = [var.type_machine]
}

run "refuse_la_moitie_d_internet" {
  command = plan
  variables {
    adresse_admin = "0.0.0.0/1"
  }
  expect_failures = [var.adresse_admin]
}
