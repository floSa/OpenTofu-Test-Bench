variable "nom" {
  description = "Préfixe de toutes les ressources"
  type        = string
  default     = "service-ia"
}

variable "type_machine" {
  description = "Taille de la machine (cx23 : 2 processeurs, 4 Go)"
  type        = string
  default     = "cx23"

  validation {
    condition     = contains(["cx23", "cpx12", "cpx22"], var.type_machine)
    error_message = "Taille hors budget : cx23, cpx12 ou cpx22 seulement."
  }
}

variable "lieu" {
  description = "Centre de données, dans l'Union européenne"
  type        = string
  default     = "hel1"

  validation {
    condition     = contains(["fsn1", "nbg1", "hel1"], var.lieu)
    error_message = "Lieu hors de l'Union européenne : choisir fsn1, nbg1 ou hel1."
  }
}

variable "adresse_admin" {
  description = "Seule adresse autorisée à se connecter, par exemple 203.0.113.7/32"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.adresse_admin)) && !endswith(var.adresse_admin, "/0")
    error_message = "Écrire une adresse IPv4 suivie de /32. L'ouverture à tout Internet (/0) est refusée."
  }
}

variable "cle_ssh_publique" {
  description = "Contenu de la clé SSH publique (fichier .pub)"
  type        = string

  validation {
    condition     = startswith(var.cle_ssh_publique, "ssh-ed25519 ")
    error_message = "Une clé publique ed25519 est attendue (elle commence par « ssh-ed25519 »)."
  }
}

variable "proteger_donnees" {
  description = "Refuse tout plan qui détruirait le disque des données"
  type        = bool
  default     = true
}
