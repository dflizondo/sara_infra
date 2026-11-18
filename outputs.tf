output "instance_public_ip" {
  description = "IP publica de tu servidor AWS para conectarte"
  value       = aws_instance.sara_server.public_ip
}

output "ssh_connection_string" {
  description = "Comando SSH para entrar a la maquina"
  value       = "ssh -i <tu-clave.pem> ubuntu@${aws_instance.sara_server.public_ip}"
}