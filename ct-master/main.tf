########################################################
# TERRAFORM-COURSE
# Date : 17/05/2026
# ver 1.0
########################################################
# Obj: Faire des opérations administratives dans le compte 
# rahaman-ct-master
########################################################


provider "aws" {
  region = "eu-west-1"  

  assume_role {
    role_arn     = "arn:aws:iam::881123263873:role/terraform-admin-role"
    session_name = "terraform-root-session"
  }
}

module "ct_master_instance" {
  source = "../modules/ct-master-instance"
  instance-type  = "t3.small"
  ami-id         = "ami-0354b051078d198b4" #Ubuntu 24.04 du 24/04/2026i
}
output "instance-docker-eip-public-ip" {
  description = "Adresse IP Elastic associée à l'instance node"
  value       = module.ct_master_instance.instance-docker-eip-public-ip
}

