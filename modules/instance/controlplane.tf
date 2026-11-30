terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
    }
  }
}

# Déclaration du bloc Data pour récupérer dynamiquement la clé depuis AWS
data "aws_key_pair" "frankfurt-kp" {
  key_name = var.key-pair-name
}

#####################################################################
# Création de l'instance EC2 controlplane t3.medium avec OS ubuntu #
#####################################################################
resource "aws_eip" "controlplane-eip" {
  domain   = "vpc"
  tags = {
    Name = "controlplane-eip"
  }
}

resource "aws_eip_association" "controlplane-eip-assoc" {
  instance_id   = aws_instance.controlplane.id
  allocation_id = aws_eip.controlplane-eip.id
}

resource "aws_instance" "controlplane" {
  ami                    = var.ami
  instance_type          = var.instance-type
  key_name               = data.aws_key_pair.frankfurt-kp.key_name  #Permet l'accès par le user ubuntu
  subnet_id              = var.subnet-id
  vpc_security_group_ids = [var.security-group-id] # vpc_security_group_ids correspond à une liste, d'où les crochets
  iam_instance_profile   = var.instance-profile

  user_data = <<-EOF
#!/bin/bash

# Configuration pour éviter les interactions lors de l'upgrade qui va suivre
echo "\$nrconf{restart} = 'a';" | tee -a /etc/needrestart/needrestart.conf
echo 'DPkg::options { "--force-confdef"; "--force-confold"; }' | tee /etc/apt/apt.conf.d/local
export DEBIAN_FRONTEND=noninteractive

# Mettre à jour le système
apt-get update
apt-get upgrade -y

# Installer AWS CLI
apt-get install -y awscli

# Désactiver le swap
swapoff -a
sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab

# Configuration réseau Kubernetes
echo "br_netfilter" >> /etc/modules-load.d/k8s.conf
modprobe br_netfilter
echo "net.bridge.bridge-nf-call-iptables = 1" >> /etc/sysctl.d/k8s.conf
echo "net.ipv4.ip_forward = 1" >> /etc/sysctl.d/k8s.conf
sysctl --system

# Installer kubeadm, kubelet et kubectl
apt-get install -y apt-transport-https ca-certificates curl bash-completion

# Installation explicite du paquet bash-completion
apt install -y bash-completion

# Configuration containerd
apt update
apt install -y containerd
mkdir -p /etc/containerd
containerd config default | sed 's/SystemdCgroup = false/SystemdCgroup = true/' > /etc/containerd/config.toml
systemctl restart containerd

# Ajouter le dépôt Kubernetes
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.37/deb/ /" | tee /etc/apt/sources.list.d/kubernetes.list
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.37/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

apt-get update
# Mettre toutes les versions disponibles dans ce fichier de logs
apt-cache madison kubeadm >> /var/log/kubernetes_versions.log 2>&1

# Installer les paquets Kubernetes nécessaires
apt-mark unhold kubelet kubeadm kubectl
apt-get install -y kubelet=1.37.2-1.1 kubeadm=1.37.2-1.1 kubectl=1.37.2-1.1
apt-mark hold kubelet kubeadm kubectl

# Initialiser le cluster Kubernetes (optionnel)
if ! kubeadm init --pod-network-cidr=10.244.0.0/16 --node-name=controlplane; then
    echo "Échec de l'initialisation du cluster Kubernetes"
    exit 1
fi

# Configurer le répertoire .kube pour root
mkdir -p /root/.kube
cp -i /etc/kubernetes/admin.conf /root/.kube/config
chown root:root /root/.kube/config

# Configurer le répertoire .kube pour ssm-user
mkdir -p /home/ssm-user/.kube
cp -i /etc/kubernetes/admin.conf /home/ssm-user/.kube/config

# Autocomplétion et alias kubectl pour root
echo 'source <(kubectl completion bash)' >> /root/.bashrc
echo 'alias k=kubectl' >> /root/.bashrc
echo 'complete -o default -F __start_kubectl k' >> /root/.bashrc

# Autocomplétion et alias kubectl pour ssm-user
echo 'source <(kubectl completion bash)' >> /home/ssm-user/.bashrc
echo 'alias k=kubectl' >> /home/ssm-user/.bashrc
echo 'complete -o default -F __start_kubectl k' >> /home/ssm-user/.bashrc

# Définir un nouveau nom d'hôte
hostnamectl set-hostname controlplane

# Attendre que le cluster soit complètement initialisé
until echo "Exécution de la commande : kubectl --kubeconfig=/etc/kubernetes/admin.conf get nodes"; kubectl --kubeconfig=/etc/kubernetes/admin.conf get nodes; do
    echo "En attente de la disponibilité du cluster..."
    sleep 10
done

# Autoriser root en SSH par clé
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
grep -q '^PermitRootLogin yes$' /etc/ssh/sshd_config || echo 'PermitRootLogin yes' >> /etc/ssh/sshd_config

mkdir -p /root/.ssh
chmod 700 /root/.ssh
# Réécrire la clé publique root dynamiquement depuis le fichier .pub
cat > /root/.ssh/authorized_keys <<-EOT
${file("${path.root}/../../student${var.account-number}-frankfurt-kp.pub")}
EOT
chmod 600 /root/.ssh/authorized_keys
cat /root/.ssh/authorized_keys

# Redémarrer SSH
systemctl restart ssh || systemctl restart sshd

# curl -L --fail https://github.com/cilium/cilium-cli/releases/download/v0.19.7/cilium-linux-amd64.tar.gz | sudo tar xz -C /usr/local/bin
# export KUBECONFIG=/etc/kubernetes/admin.conf
# cilium install

# Installer Flannel sans validation
echo "Installation de Flannel : "
kubectl --kubeconfig=/etc/kubernetes/admin.conf apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml --validate=false

echo "L'API est prête, on peut joindre le cluster."
  EOF

  user_data_replace_on_change = true

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
  }

  tags = {
    Name = "controlplane"
    user = "student"
    app  = "course"
  }
}

# --- RECUPERATION LOCALEMENT DE L'OUTPUT DE kubeadm token create --print-join-command ---------
resource "null_resource" "get_join_command" {
  # On attend impérativement l'instance ET l'association finale de son EIP
  depends_on = [aws_instance.controlplane, aws_eip.controlplane-eip]

  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = file("${path.root}/../../student${var.account-number}-frankfurt-kp.pem")

    # CORRECTION : On se connecte via l'EIP stable
    host        = aws_eip.controlplane-eip.public_ip
  }

  # 1. On attend activement que l'API K8s soit prête et on génère le token
  provisioner "remote-exec" {
    inline = [
      "echo 'Waiting for /etc/kubernetes/admin.conf to be generated...'",
      "while [ ! -f /etc/kubernetes/admin.conf ]; do sleep 5; done",
      "echo 'Kubernetes Control Plane is ready. Generating token...'",
      "sudo kubeadm token create --print-join-command > /tmp/join-command.txt", 
      "sudo cp /etc/kubernetes/admin.conf /tmp/admin.conf",
      "sudo chmod 644 /tmp/admin.conf"
    ]
  }

  # 2. On rapatrie les fichiers à la racine de l'exécution locale (Avec l'EIP et les var.account-number)
  provisioner "local-exec" {
    command = <<EOF
scp -o StrictHostKeyChecking=no -i ${path.root}/../../student${var.account-number}-frankfurt-kp.pem ubuntu@${aws_eip.controlplane-eip.public_ip}:/tmp/join-command.txt ${path.root}/print-join-command${var.account-number}.txt
scp -o StrictHostKeyChecking=no -i ${path.root}/../../student${var.account-number}-frankfurt-kp.pem ubuntu@${aws_eip.controlplane-eip.public_ip}:/tmp/admin.conf ${path.root}/admin${var.account-number}.conf
EOF
  }
}
  
