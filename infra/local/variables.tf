variable "modele" {
  description = "Nom du faux modèle annoncé par l'API"
  type        = string
  default     = "faux-modele-1"
}

variable "port" {
  description = "Port de l'API sur la machine (127.0.0.1 seulement)"
  type        = number
  default     = 18200

  validation {
    condition     = var.port >= 18200 && var.port <= 18209
    error_message = "Le port doit être compris entre 18200 et 18209."
  }
}
