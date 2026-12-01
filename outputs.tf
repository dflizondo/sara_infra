output "instance_public_ip" {
  description = "IP publica de tu servidor AWS"
  value       = aws_instance.sara_server.public_ip
}

output "ssh_connection_command" {
  description = "Comando directo para conectarte por SSH"
  value       = "ssh -i <tu-clave.pem> ubuntu@${aws_instance.sara_server.public_ip}"
}

output "vpc_id" {
  description = "ID de la VPC creada"
  value       = aws_vpc.sara_vpc.id
}
