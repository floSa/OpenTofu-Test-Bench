variable "nom" {
  description = "Préfixe de toutes les ressources de cet environnement"
  type        = string
  validation {
    condition     = startswith(var.nom, "banc-tofu-")
    error_message = "Le nom doit commencer par banc-tofu- : ce moteur Docker sert à d'autres projets."
  }
}

variable "modele" {
  description = "Nom du faux modèle annoncé par l'API"
  type        = string
}

variable "port" {
  description = "Port de l'API sur la machine (127.0.0.1 seulement)"
  type        = number
}

variable "memoire" {
  description = "Mémoire maximale de chaque conteneur, en Mo"
  type        = number
  default     = 512
}
