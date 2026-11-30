variable "instance-type" {
  description = "Type d'instance"
  type        = string
}

variable "ami" {
  description = "AMI Ubuntu pour la région"
  type        = string
}

variable "subnet-id" {
  description = "ID du subnet"
  type        = string
}

variable "security-group-id" {
  description = "ID du security group"
  type        = string
}

variable "key-pair-name" {
  description = "key pair pour la region et le compte AWS"
  type        = string
}

variable "instance-profile" {
  description = "Nom de l'instance profile pour les instances"
  type        = string
}

variable "account-number" {
  description = "Numero du compte student AWS"
  type        = string
}



