#####################################################################
# Création de l'instance EC2 node t3.medium avec OS ubuntu #
#####################################################################
resource "aws_eip" "instance-docker-eip" {
  domain = "vpc"
  tags = {
    Name = "instance-docker-eip"
  }
}

resource "aws_eip_association" "instance-docker-eip-assoc" {
  instance_id   = aws_instance.instance-docker.id
  allocation_id = aws_eip.instance-docker-eip.id
}

resource "aws_instance" "instance-docker" {
  ami                  = var.ami-id
  instance_type        = var.instance-type
  key_name             = "eu-west-1-KP" # Permet l'accès par le user ubuntu
  
  vpc_security_group_ids = ["sg-00b4a1b36fa684990"] 
  
  subnet_id            = "subnet-09271a7f218eec578" # subnet par défaut
  tags = {
    Name = "docker-instance"
  }
  user_data = <<-EOF
    #!/bin/bash
    exec > >(logger -t user-data-setup) 2>&1
    set -e

    # Attendre que cloud-init ait fini de manipuler apt en arrière-plan
    echo "Attente du déverrouillage d'apt..."
    cloud-init status --wait

    # Mise à jour des index des dépôts (nécessaire pour choper noble-updates)
    apt-get update -y

    # Installation directe (docker.io sera installé automatiquement comme dépendance)
    apt-get install -y awscli curl docker-compose-v2

    # Ajoute l'utilisateur 'ubuntu' au groupe docker
    groupadd -f docker
    usermod -aG docker ubuntu

    # Ouvre les droits du socket (permet l'accès immédiat sans reco ou newgrp)
    chmod 666 /var/run/docker.sock
  EOF
}
