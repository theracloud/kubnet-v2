output "instance-docker-eip-public-ip" {
  description = "Adresse IP Elastic associée à l'instance node"
  value       = aws_eip.instance-docker-eip.public_ip
}




