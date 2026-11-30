########################################################
# KUBNET-COURSE
# Date : 16/08/2026
# ver 2.0
########################################################
# Pour créer un nouveau compte 9, copier le bloc "--student0 ACCCOUNT--"
# -Dans notepad++, remplacer student0 par student9
# -après avoir créer un compte AWS student9 par CT/account factory
#   créer un role student-admin-role avec policy administratorAccess
#   avec la trust policy:
#   {
#     "Version": "2012-10-17",
#     "Statement": [
#         {
#             "Effect": "Allow",
#             "Principal": {
#                 "AWS": "arn:aws:iam::881123263873:root"
#             },
#             "Action": "sts:AssumeRole"
#         }
#     ]
#   }
# -Ajouter dans le compte 881123263873/role:ec2-ssm-role/policy:
# assume-role-student-target-account/
# arn:aws:iam::<new_account_id>:role/student-admin-role"
########################################################

#-------------student2 ACCOUNT--------------------------
provider "aws" {
  alias  = "target_account_student2"
  region = "eu-central-1"

  assume_role {
    role_arn     = "arn:aws:iam::096632469573:role/terraform-admin-role"
    session_name = "student-root-session"
  }
}
#-------------student3 ACCOUNT--------------------------
provider "aws" {
  alias  = "target_account_student3"
  region = "eu-central-1"

  assume_role {
    role_arn     = "arn:aws:iam::629061775190:role/terraform-admin-role"
    session_name = "student-root-session"
  }
}

# Récupère la zone DNS existante dans le compte rahaman-ct-master
data "aws_route53_zone" "theracloud" {
  name         = "theracloud.fr."
  private_zone = false
}

locals {
  dns_records = {
    # --- Instances 0 ---
    "controlplane0" = module.instance0.controlplane-eip-public-ip
    "node0"         = module.instance0.node-eip-public-ip

    # --- Instances 1 ---
    "controlplane1" = module.instance1.controlplane-eip-public-ip
    "node1"         = module.instance1.node-eip-public-ip
  }
}

resource "aws_route53_record" "instances_dns" {
  for_each = local.dns_records

  zone_id = data.aws_route53_zone.theracloud.zone_id
  
  # each.key sera "controlplane0", "node0", etc.
  name    = "${each.key}.theracloud.fr" 
  type    = "A"
  ttl     = 300

  # each.value sera l'IP publique correspondante
  records = [each.value]
}

#-------------student0 ACCOUNT--------------------------
provider "aws" {
  alias  = "target_account_student0"
  region = "eu-central-1"

  assume_role {
    role_arn     = "arn:aws:iam::383946777299:role/terraform-admin-role"
    session_name = "student-root-session"
  }
}

module "vpc0" {
  source = "../modules/vpc"
  availability-zone-a = "eu-central-1a"
  availability-zone-b = "eu-central-1b"
  providers = {
    aws = aws.target_account_student0
  }
}

module "iam0" {
  source = "../modules/iam"
  providers = {
    aws = aws.target_account_student0
  }
}

module "lambda-scheduler0" {
  source = "../modules/lambda-scheduler"
  providers = {
    aws = aws.target_account_student0
  }
}

module "instance0" {
  source            = "../modules/instance"
  ami               = "ami-03b3b5f65db7e5c6f"
  instance-type     = "t3.medium"
  subnet-id         = module.vpc0.subnet-public-a-id
  security-group-id = module.vpc0.instance-sg-id
  instance-profile  = module.iam0.instance-profile-name
  account-number    = 0
  key-pair-name     = "frankfurt-kp"
  providers = {
    aws = aws.target_account_student0
  }
}


# Fichier credentials local
resource "local_file" "student0-credentials" {
  content = <<-EOT
# student0-credentials.txt - Généré par Terraform
# Compte AWS ID   : ${module.iam0.aws_caller_identity_current_account_id} 
# Utilisateur IAM : ${module.iam0.student-name} (limited policy)
# Région          : eu-central-1

Controlplane0 Public IP Address : ${module.instance0.controlplane-eip-public-ip}
Node0         Public IP Address : ${module.instance0.node-eip-public-ip}

https://console.aws.amazon.com)
Account ID : ${module.iam0.aws_caller_identity_current_account_id} 
Username   : ${module.iam0.student-name}
Password   : ${module.iam0.student-password}
EOT

  filename = "${path.cwd}/student0-credentials.txt"
}


########################## OUTPUTS STUDENT 0 GLOBAL ##################################
output "student0-account-info" {
  value = module.iam0.aws_caller_identity_current_account_id
}

########################## OUTPUT VPC ##################################


####################### OUTPUT STUDENT 0 IAM ########################
output "student0-password" {
  value = module.iam0.student-password
  sensitive = true
}

output "student0-instance-profile-name" {
  value = module.iam0.instance-profile-name
}

####################### OUTPUT MODULE STUDENT0 INSTANCE ########################
output "controlplane0-id" {
  value       = module.instance0.controlplane-id
}

output "node0-id" {
  value       = module.instance0.node-id
}


output "controlplane0-ip-info" {
  value       = module.instance0.controlplane-eip-public-ip
}

output "node0-ip-info" {
  value       = module.instance0.node-eip-public-ip
}


output "controlplane0-key-pair-name" {
  value       = module.instance0.controlplane-key-pair-name
}

output "node0-key-pair-name" {
  value       = module.instance0.node-key-pair-name
}


####################### OUTPUT STUDENT 0 LAMBDA-SCHEDULER ########################
output "student0-all-resource-names" {
  value = module.lambda-scheduler0.all-resource-names
}

#-------------student1 ACCOUNT--------------------------
provider "aws" {
  alias  = "target_account_student1"
  region = "eu-central-1"

  assume_role {
    role_arn     = "arn:aws:iam::154731698482:role/terraform-admin-role"
    session_name = "student-root-session"
  }
}

module "vpc1" {
  source = "../modules/vpc"
  availability-zone-a = "eu-central-1a"
  availability-zone-b = "eu-central-1b"
  providers = {
    aws = aws.target_account_student1
  }
}

module "iam1" {
  source = "../modules/iam"
  providers = {
    aws = aws.target_account_student1
  }
}

module "lambda-scheduler1" {
  source = "../modules/lambda-scheduler"
  providers = {
    aws = aws.target_account_student1
  }
}

module "instance1" {
  source            = "../modules/instance"
  ami               = "ami-03b3b5f65db7e5c6f"
  instance-type     = "t3.medium"
  subnet-id         = module.vpc1.subnet-public-a-id
  security-group-id = module.vpc1.instance-sg-id
  instance-profile  = module.iam1.instance-profile-name
  account-number    = 1
  key-pair-name     = "frankfurt-kp"
  providers = {
    aws = aws.target_account_student1
  }
}


# Fichier credentials local
resource "local_file" "student1-credentials" {
  content = <<-EOT
# student1-credentials.txt - Généré par Terraform
# Compte AWS ID   : ${module.iam1.aws_caller_identity_current_account_id}
# Utilisateur IAM : ${module.iam1.student-name} (limited policy)
# Région          : eu-central-1

controlplane1 Public IP Address : ${module.instance1.controlplane-eip-public-ip}
node1         Public IP Address : ${module.instance1.node-eip-public-ip}

https://console.aws.amazon.com)
Account ID : ${module.iam1.aws_caller_identity_current_account_id}
Username   : ${module.iam1.student-name}
Password   : ${module.iam1.student-password}
EOT

  filename = "${path.cwd}/student1-credentials.txt"
}


########################## OUTPUTS STUDENT 1 GLOBAL ##################################
output "student1-account-info" {
  value = module.iam1.aws_caller_identity_current_account_id
}

########################## OUTPUT VPC ##################################


####################### OUTPUT STUDENT 1 IAM ########################
output "student1-password" {
  value = module.iam1.student-password
  sensitive = true
}

output "student1-instance-profile-name" {
  value = module.iam1.instance-profile-name
}

####################### OUTPUT MODULE student1 INSTANCE ########################
output "controlplane1-id" {
  value       = module.instance1.controlplane-id
}

output "node1-id" {
  value       = module.instance1.node-id
}


output "controlplane1-ip-info" {
  value       = module.instance1.controlplane-eip-public-ip
}

output "node1-ip-info" {
  value       = module.instance1.node-eip-public-ip
}


output "controlplane1-key-pair-name" {
  value       = module.instance1.controlplane-key-pair-name
}

output "node1-key-pair-name" {
  value       = module.instance1.node-key-pair-name
}


####################### OUTPUT STUDENT 1 LAMBDA-SCHEDULER ########################
output "student1-all-resource-names" {
  value = module.lambda-scheduler1.all-resource-names
}

