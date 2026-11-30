output "controlplane-id" {
  description = "ID de l'instance EC2"
  value       = aws_instance.controlplane.id
}

output "node-id" {
  description = "ID de l'instance EC2"
  value       = aws_instance.node.id
}

output "controlplane-eip-public-ip" {
  description = "Adresse IP Elastic associée à l'instance controlplane"
  value       = aws_eip.controlplane-eip.public_ip
}

output "node-eip-public-ip" {
  description = "Adresse IP Elastic associée à l'instance node"
  value       = aws_eip.node-eip.public_ip
}

output "controlplane-key-pair-name" {
  description = "KP associée au controlplane"
  value       = aws_instance.controlplane.key_name 
}

output "node-key-pair-name" {
  description = "KP associée au node"
  value       = aws_instance.node.key_name
}




