import boto3

# --- CONFIGURATION CENTRALISÉE ---
REGION = "eu-central-1"
ROLE_NAME_TO_ASSUME = "terraform-admin-role"  # Le nom du rôle présent sur les comptes cibles
TARGET_TAGS = [{"Name": "tag:app", "Values": ["course"]}]

# Liste de vos comptes (Ajoutez simplement les nouveaux IDs ici)
ACCOUNT_IDS = [
    "383946777299",
    "154731698482",
    "096632469573",
    "629061775190",
]
# ----------------------------------


def get_assumed_role_session(account_id, role_name, region):
    """Crée une session boto3 en assumant un rôle IAM sur un compte cible."""
    sts_client = boto3.client("sts")
    role_arn = f"arn:aws:iam::{account_id}:role/{role_name}"

    print(f"🔑 Connexion au compte {account_id} via le rôle {role_name}...")

    assumed_role_object = sts_client.assume_role(
        RoleArn=role_arn, RoleSessionName="StartInstancesAutomationSession"
    )

    credentials = assumed_role_object["Credentials"]

    return boto3.Session(
        aws_access_key_id=credentials["AccessKeyId"],
        aws_secret_access_key=credentials["SecretAccessKey"],
        aws_session_token=credentials["SessionToken"],
        region_name=region,
    )


def start_ec2_instances_in_session(session, account_id):
    """Recherche et démarre les instances EC2 basées sur les filtres de tags."""
    ec2_client = session.client("ec2")

    # 1. MODIFICATION : Rechercher les instances qui sont ARRÊTÉES et qui ont le tag
    filters = TARGET_TAGS + [{"Name": "instance-state-name", "Values": ["stopped"]}]

    response = ec2_client.describe_instances(Filters=filters)

    instance_ids = []
    for reservation in response["Reservations"]:
        for instance in reservation["Instances"]:
            instance_ids.append(instance["InstanceId"])

    # 2. MODIFICATION : Démarrer les instances trouvées
    if instance_ids:
        print(
            f"🚀 {len(instance_ids)} instance(s) arrêtée(s) trouvée(s) sur le compte {account_id}. Démarrage en cours..."
        )
        ec2_client.start_instances(InstanceIds=instance_ids)
        print(f"✅ Demande de démarrage envoyée pour : {instance_ids}")
    else:
        print(f"ℹ️ Aucune instance arrêtée avec le tag app=course sur le compte {account_id}.")


def main():
    # --- ÉTAPE 1 : Démarrer les instances du compte maître courant ---
    print("👉 Traitement du compte Maître (Local)...")
    local_session = boto3.Session(region_name=REGION)
    
    try:
        local_account_id = boto3.client("sts").get_caller_identity()["Account"]
        start_ec2_instances_in_session(local_session, f"{local_account_id} (Maître)")
    except Exception as e:
        print(f"❌ Erreur sur le compte maître : {e}")

    print("-" * 50)

    # --- ÉTAPE 2 : Boucler sur les comptes membres de la liste ---
    for account_id in ACCOUNT_IDS:
        try:
            print(f"👉 Traitement du compte membre : {account_id}")
            # Assumer le rôle
            target_session = get_assumed_role_session(
                account_id, ROLE_NAME_TO_ASSUME, REGION
            )
            # Démarrer les instances
            start_ec2_instances_in_session(target_session, account_id)
        except Exception as e:
            print(
                f"❌ Erreur lors du traitement du compte {account_id}. Vérifiez les permissions de confiance (Trust Policy)."
            )
            print(f"Détail de l'erreur : {e}")

        print("-" * 50)


if __name__ == "__main__":
    main()
