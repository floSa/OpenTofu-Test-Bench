# Moteur Docker simulé : rien n'est créé, le test tient en quelques secondes.
mock_provider "docker" {}

variables {
  nom    = "banc-tofu-test"
  modele = "faux-modele-1"
  port   = 18209
}

run "api_reservee_a_la_machine" {
  command = plan
  assert {
    condition     = alltrue([for p in docker_container.api.ports : p.ip == "127.0.0.1"])
    error_message = "L'API ne doit pas être ouverte au réseau."
  }
}

run "base_sans_port_ouvert" {
  command = plan
  assert {
    condition     = length(docker_container.base.ports) == 0
    error_message = "La base ne doit publier aucun port."
  }
}

run "image_partagee_conservee" {
  command = plan
  assert {
    condition     = docker_image.postgres.keep_locally
    error_message = "L'image de PostgreSQL sert à d'autres projets."
  }
}

run "refuse_un_autre_prefixe" {
  command = plan
  variables { nom = "service-important" }
  expect_failures = [var.nom]
}
