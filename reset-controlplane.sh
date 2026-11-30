# A l'issue de l'installation, k get node donnera notReady
# Cela devrait se resoudre en installant flannel par :
# kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
# coreDNS et un deploiement de base devraient passer en running, si il y a 2 noeuds à cause du taint. Sinon Pending
# Pour enlever le taint du controlplane : kubectl taint nodes controlplane1 node-role.kubernetes.io/control-plane:NoSchedule-

# A noter que si on installe calico à la place de flannel par Helm ou via les 2 manifests:
# helm repo add projectcalico https://docs.tigera.io/calico/charts
# kubectl create namespace tigera-operator
# helm install calico projectcalico/tigera-operator --version v3.29.2 --namespace tigera-operator
# watch kubectl get pods -n calico-system
# On peut attendre longtemps car aucun pod n'est créé dans calico-system mais un opérateur est bien créé dans tigera-operator

# on peut créér le fichier de config sur le node par scp .kube/config  node11:/root/.kube/

# ----- Commands to run on controlplane0 -----
echo "Running commands on controlplane0"

# Interface réseau à utiliser
INTERFACE="ens5"

# Récupérer l'adresse IP de l'interface
CONTROL_PLANE_IP=$(ip addr show "$INTERFACE" | grep "inet " | awk '{print $2}' | cut -d'/' -f1)

# Vérifier si l'adresse IP a été récupérée
if [ -z "$CONTROL_PLANE_IP" ]; then
  echo "Error: Could not retrieve IP address for interface $INTERFACE. Please check the interface name and configuration."
  exit 1
fi

POD_NETWORK_CIDR="10.244.0.0/16" 

# Reset kubeadm
kubeadm reset --force

# Clean file system
rm -rf /etc/kubernetes/*
rm -rf /var/lib/kubelet/*
rm -rf /var/lib/etcd/*
rm -rf /root/.kube/*

# Clean network
ip link list | grep cali | awk '{print $2}' | cut -c 1-15 | xargs -I {} ip link delete {}
ip link delete tunl0 2>/dev/null
ip link delete flannel.1 2>/dev/null
ip route flush proto bird
iptables -F -t nat && iptables -X -t nat
iptables -F && iptables -X
rm -f /etc/cni/net.d/*

# Restart kubelet
systemctl daemon-reload
systemctl restart kubelet

# Initialize cluster
kubeadm init --pod-network-cidr="$POD_NETWORK_CIDR" --control-plane-endpoint="$CONTROL_PLANE_IP:6443" --upload-certs

# Configure kubectl
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

# Print join command
echo "Please execute the following command on node01:"
kubeadm token create --print-join-command
