#####################################################################
# Création de l'instance EC2 node t3.medium avec OS ubuntu #
#####################################################################
resource "aws_eip" "node-eip" {
  domain = "vpc"
  tags = {
    Name = "node-eip"
  }
}

resource "aws_eip_association" "node-eip-assoc" {
  instance_id   = aws_instance.node.id
  allocation_id = aws_eip.node-eip.id
}

resource "aws_instance" "node" {
  ami                    = var.ami
  instance_type          = var.instance-type
  key_name               = data.aws_key_pair.frankfurt-kp.key_name  #Permet l'accès par le user ubuntu
  subnet_id              = var.subnet-id
  vpc_security_group_ids = [var.security-group-id]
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
apt-cache madison kubeadm >> /var/log/kubernetes_versions.log 2>&1

# Installer les paquets Kubernetes nécessaires
apt-mark unhold kubelet kubeadm kubectl
apt-get install -y kubelet=1.37.2-1.1 kubeadm=1.37.2-1.1 kubectl=1.37.2-1.1
apt-mark hold kubelet kubeadm kubectl

# Créer les répertoires .kube
mkdir -p /root/.kube
mkdir -p /home/ssm-user/.kube

# Autocomplétion et alias kubectl pour root
echo 'source <(kubectl completion bash)' >> /root/.bashrc
echo 'alias k=kubectl' >> /root/.bashrc
echo 'complete -o default -F __start_kubectl k' >> /root/.bashrc

# Autocomplétion et alias kubectl pour ssm-user
echo 'source <(kubectl completion bash)' >> /home/ssm-user/.bashrc
echo 'alias k=kubectl' >> /home/ssm-user/.bashrc
echo 'complete -o default -F __start_kubectl k' >> /home/ssm-user/.bashrc

# Définir un nouveau nom d'hôte pour le node
hostnamectl set-hostname node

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

echo "L'API est prête, on peut joindre le cluster."
EOF

  user_data_replace_on_change = true
  root_block_device {
    volume_type = "gp3"
    volume_size = 20
  }

  tags = {
    Name = "node"
    user = "student"
    app  = "course"
  }
}

#####################################################################
# Lecture dynamique du fichier de join une fois généré
#####################################################################
data "local_file" "join_cmd" {
  filename   = "${path.root}/print-join-command${var.account-number}.txt"
  depends_on = [null_resource.get_join_command] # Attend impérativement que le fichier soit rapatrié du master
}

####################################################################
# Exécution du Join sur le Worker avec validation d'état
#####################################################################
resource "null_resource" "join_worker" {
  # On dépend de l'instance, de son EIP, et de la DATA source qui lit le fichier
  depends_on = [aws_instance.node, aws_eip.node-eip, data.local_file.join_cmd]

  connection {
    type        = "ssh"
    user        = "ubuntu" # <-- CORRECTION : Utiliser l'utilisateur par défaut d'Ubuntu sur AWS
    private_key = file("${path.root}/../../student${var.account-number}-frankfurt-kp.pem")
    host        = aws_eip.node-eip.public_ip
  }

  provisioner "remote-exec" {
    inline = [
      # 1. Attendre que le user_data du Worker soit complètement terminé
      "echo \"Attente de la fin de l'installation des paquets sur le Worker...\"",
      "while [ ! -f /usr/bin/kubeadm ]; do sleep 5; done",

      # 2. Validation de la disponibilité de l'API Control Plane via l'IP privée
      "echo \"Vérification de la disponibilité de l'API Control Plane...\"",
      "until curl -sk https://${aws_instance.controlplane.private_ip}:6443/healthz | grep -q 'ok'; do echo \"L'API Kubernetes n'est pas encore prête, attente...\"; sleep 5; done",
      "echo \"L'API Control Plane est en ligne !\"",

      # 3. Préparer le dossier kube pour l'utilisateur ubuntu et root
      "mkdir -p $HOME/.kube",
      "sudo mkdir -p /root/.kube",

      # 4. Activer et démarrer kubelet (Le correctif manquant)
      "sudo systemctl enable --now kubelet"
    ]
  }

  # 4. Copie de la configuration admin dans le répertoire de l'user 'ubuntu' (qui a les droits d'écriture en SSH)
  provisioner "file" {
    source      = "${path.root}/admin${var.account-number}.conf"
    destination = "/home/ubuntu/.kube/config"
  }

  # 5. Exécution sécurisée du join avec le contenu de la data source et mise en place de la conf pour root
  provisioner "remote-exec" {
    inline = [
      # Copier le fichier de conf chez root maintenant qu'il est sur la machine
      "sudo cp /home/ubuntu/.kube/config /root/.kube/config",
      
      # Exécution du kubeadm join avec sudo
      "echo 'Exécution de la commande de join...'",
      "sudo ${trimspace(data.local_file.join_cmd.content)}"
    ]
  }
}

