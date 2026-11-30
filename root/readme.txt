Si on veut utiliser 1 plateforme  : cp main.0 main.tf # student0: formateur seulement
...
Si on veut utiliser 4 plateformes : cp main.3 main.tf # student 0 à student 3: formateur + 3 students

---------Connaître l'Access Key ID et la Secret Access Key ID de Student0-------------
terraform state pull | jq -r '.resources[] | select(.module=="module.iam0" and .type=="aws_iam_access_key" and .name=="student-key") | .instances[0].attributes.id'

terraform state pull | jq -r '.resources[] | select(.module=="module.iam0" and .type=="aws_iam_access_key" and .name=="student-key") | .instances[0].attributes.secret'


------Arrêter ou démarrer toutes les instances de tous les comptes---------
il y a 2 scripts python3 utilisables en venv par:
-pour y entrer :
source venv/bin/activate
-pour en sortir:
deactivate

Les 2 scripts vont arrêter/démarrer toutes les instances tagguées avec app=course sur tous les account-id mentionnés dans la liste au début des scripts
Pour l'instant, student0 à student3 sont concernés. 

# Si on exécute les scripts et qu'il manque boto3
python3 -m ensurepip --upgrade
python -m pip install boto3

python3 stop-all-instances.py
python3 stop-all-instances.py


-----------Détruire un cluster complet---------
terraform destroy \
  -target=module.instance0.aws_instance.controlplane \
  -target=module.instance0.aws_instance.node \
  -target=module.instance1.aws_instance.controlplane \
  -target=module.instance1.aws_instance.node
  
terraform apply -auto-approve

----------Pour installer flannel ou cilium----------
cp ../modules/instance/controlplane.flannel ../modules/instance/controlplane.tf
cp ../modules/instance/controlplane.cilium ../modules/instance/controlplane.tf
terraform destroy #Pour remettre tout à jour car le simple terraform apply ne mettrait à jour que l'instance controlplane et pas la node
terraform apply

-------------------Installer Cilium à la place de Flannel---------------
# Vérification si la dernière version de Cilium est disponible
CILIUM_CLI_VERSION=$(curl -fsSL https://raw.githubusercontent.com/cilium/cilium-cli/main/stable.txt)
echo "Version: '$CILIUM_CLI_VERSION'"

# Installation de la CLI Cilium
CLI_ARCH=amd64
[ "$(uname -m)" = "aarch64" ] && CLI_ARCH=arm64
curl -fL --remote-name-all "https://github.com/cilium/cilium-cli/releases/download/${CILIUM_CLI_VERSION}/cilium-linux-${CLI_ARCH}.tar.gz"{,.sha256sum}
sha256sum --check "cilium-linux-${CLI_ARCH}.tar.gz.sha256sum"
sudo tar xzvfC "cilium-linux-${CLI_ARCH}.tar.gz" /usr/local/bin
rm -f "cilium-linux-${CLI_ARCH}.tar.gz"{,.sha256sum}

# Supprimer Flannel
kubectl delete namespace kube-flannel --ignore-not-found
rm /etc/cni/net.d/10-flannel.conflist

# A faire sur controlplane et node
ip -d link show type vxlan
ip link del flannel.1 2>/dev/null || true


cilium install --set ipam.operator.clusterPoolIPv4PodCIDRList="{10.244.0.0/16}"

cilium status 

k get pod -A 
--------------------------------------------------
  
