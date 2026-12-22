output "adresse_ip" {
  value = hcloud_server.api.ipv4_address
}

output "tunnel" {
  description = "Commande qui rend l'API joignable sur http://127.0.0.1:18200"
  value       = "ssh -N -L 18200:127.0.0.1:8000 root@${hcloud_server.api.ipv4_address}"
}
