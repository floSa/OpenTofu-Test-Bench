# Le réseau privé où l'API et la base se parlent.
resource "docker_network" "prive" {
  name = "${var.nom}-reseau"
}

# Le disque qui garde les données de la base.
resource "docker_volume" "donnees" {
  name = "${var.nom}-donnees"
}

# Un mot de passe tiré au hasard, une seule fois.
resource "random_password" "base" {
  length  = 24
  special = false
}

# keep_locally : cette image sert à d'autres projets, ne jamais la supprimer.
resource "docker_image" "postgres" {
  name         = "postgres:17.12-alpine@sha256:f9cf3e1f0066f0eb0c48707d864f0ac5941e9ff454a072077d97a4d278d07d73"
  keep_locally = true
}

resource "docker_container" "base" {
  name        = "${var.nom}-base"
  image       = docker_image.postgres.image_id
  memory      = var.memoire
  memory_swap = var.memoire # à écrire : sinon Docker choisit 1024 et chaque plan propose de le corriger
  restart     = "unless-stopped"
  wait        = true
  env         = ["POSTGRES_PASSWORD=${random_password.base.result}"]

  networks_advanced {
    name    = docker_network.prive.name
    aliases = ["base"]
  }
  volumes {
    volume_name    = docker_volume.donnees.name
    container_path = "/var/lib/postgresql/data"
  }
  healthcheck {
    test         = ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U postgres"]
    interval     = "2s"
    timeout      = "3s"
    retries      = 30
    start_period = "0s"
  }
}

# L'image de l'API, construite depuis infra/app et refaite quand un fichier change.
resource "docker_image" "api" {
  name = "${var.nom}-api:local"
  build {
    context = "${path.module}/../../app"
  }
  triggers = {
    contenu = sha256(join("", [for f in ["app.py", "Dockerfile"] : filesha256("${path.module}/../../app/${f}")]))
  }
}

resource "docker_container" "api" {
  name        = "${var.nom}-api"
  image       = docker_image.api.image_id
  memory      = var.memoire
  memory_swap = var.memoire # à écrire : sinon Docker choisit 1024 et chaque plan propose de le corriger
  restart     = "unless-stopped"
  wait        = true
  env = [
    "MODELE=${var.modele}",
    "BASE_URL=postgresql://postgres:${random_password.base.result}@base:5432/postgres",
  ]

  networks_advanced {
    name = docker_network.prive.name
  }
  ports {
    internal = 8000
    external = var.port
    ip       = "127.0.0.1"
  }
  healthcheck {
    test     = ["CMD", "python", "-c", "import urllib.request as u; u.urlopen('http://127.0.0.1:8000/sante')"]
    interval = "2s"
    timeout  = "5s"
    retries  = 30
  }
  depends_on = [docker_container.base]
}
