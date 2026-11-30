terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
    }
  }
}

# Définition du VPC
resource "aws_vpc" "vpc" {
  cidr_block = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support = true

  tags = {
    Name = "course-vpc"    
  }
}

# Subnet public-a
resource "aws_subnet" "public-a" {
  vpc_id     = aws_vpc.vpc.id
  cidr_block = "10.0.0.0/24"
  availability_zone = var.availability-zone-a
  map_public_ip_on_launch = true

  tags = {
    Name = "course-vpc-public-subnet-a"
    "kubernetes.io/role/elb" = "1"
    user = "student"
  }
}
# Subnet public-b
resource "aws_subnet" "public-b" {
  vpc_id     = aws_vpc.vpc.id
  cidr_block = "10.0.1.0/24"
  availability_zone = var.availability-zone-b
  map_public_ip_on_launch = true

  tags = {
    Name = "course-vpc-public-subnet-b"
    "kubernetes.io/role/elb" = "1"
    user = "student"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc.id

  tags = {
    Name = "course-vpc-igw"
  }
}

# Route table pour le subnet public
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "course-vpc-public-rt"
  }
}

# Association de la route table au subnet public-a
resource "aws_route_table_association" "public-a" {
  subnet_id      = aws_subnet.public-a.id
  route_table_id = aws_route_table.public.id
}
# Association de la route table au subnet public-b
resource "aws_route_table_association" "public-b" {
  subnet_id      = aws_subnet.public-b.id
  route_table_id = aws_route_table.public.id
}

resource "aws_ec2_managed_prefix_list" "ip-prefix-list" {
  name           = "course-ip-prefix-list"
  address_family = "IPv4"
  max_entries    = 10  # Augmentez cette valeur pour permettre plus d'entrées - on ne peut pas aller au delà

  entry {
    cidr        = "176.142.169.185/32"
    description = "Student IP address"
  }

  entry {
    cidr        = "3.248.82.85/32"
    description = "rahaman-ct-master-command-host"
  }

  entry {
    cidr        = "193.8.60.254/32"
    description = "Digicomp Lausanne/Genève"
  }

  entry {
    cidr        = "217.71.240.94/32"
    description = "Digicomp Lausanne"
  }
}

resource "aws_security_group" "student-sg" {
  name        = "course-student-sg"
  vpc_id      = aws_vpc.vpc.id  # Référence au VPC précédemment créé

  # Règle d'entrée pour le port HTTP depuis Internet
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow HTTP traffic from anywhere"
  }

  # Règle d'entrée pour le port HTTPS depuis Internet
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow HTTPS traffic from anywhere"
  }

  # Règle d'entrée pour le port TCP 6443 depuis ip-prefix-list
  ingress {
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    prefix_list_ids  = [aws_ec2_managed_prefix_list.ip-prefix-list.id]
    description = "Allow Kubectl traffic from ip-prefix-list"
  }

  # Règle d'entrée pour le port SSH depuis ip-prefix-list
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    prefix_list_ids  = [aws_ec2_managed_prefix_list.ip-prefix-list.id]
    description = "Allow Kubectl traffic from ip-prefix-list"
  }

  # Règle d'entrée pour le port TCP 8080 depuis ip-prefix-list
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    prefix_list_ids  = [aws_ec2_managed_prefix_list.ip-prefix-list.id]
    description = "Allow TCP 8080 traffic from ip-prefix-list"
  }

  # Règle d'entrée pour le range TCP 30000-32767 depuis ip-prefix-list
  ingress {
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    prefix_list_ids  = [aws_ec2_managed_prefix_list.ip-prefix-list.id]
    description = "Allow NodePort traffic from ip-prefix-list"
  }

  # Règle d'entrée pour ICMP-All depuis ip-prefix-list
  ingress {
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    prefix_list_ids  = [aws_ec2_managed_prefix_list.ip-prefix-list.id]
    description = "Allow ICMP traffic from ip-prefix-list"
  }

  # Règle d'entrée pour tout le trafic depuis le SG lui-même
  ingress {
    from_port                = 0
    to_port                  = 0
    protocol                 = "-1"
    self                     = true
    description = "Allow traffic inside the SG itself"
  }

  # Règle de sortie par défaut (tout le trafic autorisé)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "course-student-sg"
  }
}


