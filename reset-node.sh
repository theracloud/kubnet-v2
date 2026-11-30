# ----- Commands to run on node01 -----
echo "Running commands on node01"

# Reset kubeadm
kubeadm reset --force

# Clean file system
rm -rf /etc/kubernetes/*
rm -rf /var/lib/kubelet/*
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
