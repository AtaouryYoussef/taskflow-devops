#!/usr/bin/env bash
# Toute l'infrastructure en une commande. À lancer dans Azure Cloud Shell (Bash).
#
#   bash infra.sh up        crée le serveur, K3s et la supervision, puis déploie l'application
#   bash infra.sh recreate  détruit tout puis recrée tout
#   bash infra.sh down      détruit tout (arrête la consommation du crédit)
#   bash infra.sh stop      éteint le serveur (à faire après chaque séance)
#   bash infra.sh start     rallume le serveur
#   bash infra.sh info      affiche les adresses et le mot de passe Grafana
#   bash infra.sh admin     donne à kubectl l'accès administrateur au cluster
set -euo pipefail
cd "$(dirname "$0")"

RG=rg-taskflow
VM=vm-taskflow
STATE_RG=rg-taskflow-tfstate
SIZES="Standard_B2as_v2 Standard_B2s_v2 Standard_B2als_v2 Standard_B2ls_v2"

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERREUR : %s\n' "$*" >&2; exit 1; }

load_config() {
  [ -f config.env ] || die "fichier config.env absent. Lancez : cp config.env.example config.env puis code config.env"
  # shellcheck disable=SC1091
  . ./config.env
  case "${EMAIL:-}" in
    "" | votre.adresse@*) die "renseignez EMAIL dans config.env" ;;
  esac
  export TF_VAR_email="$EMAIL" TF_VAR_smtp_password="${SMTP_PASSWORD:-}"
  ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
  export ARM_SUBSCRIPTION_ID
}

check_github() {
  gh auth status > /dev/null 2>&1 || die "connectez GitHub d'abord : gh auth login"
  REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner) || die "ce dossier n'est pas un clone de votre dépôt GitHub"
}

# L'abonnement étudiant limite les régions et les tailles : on cherche une combinaison permise.
choose_location() {
  if [ -n "$(az vm list -g "$RG" --query "[0].id" -o tsv 2> /dev/null)" ]; then
    TF_VAR_location=$(az vm show -g "$RG" -n "$VM" --query location -o tsv)
    TF_VAR_vm_size=$(az vm show -g "$RG" -n "$VM" --query hardwareProfile.vmSize -o tsv)
  else
    say "Recherche d'une région et d'une taille de machine autorisées"
    local regions region size available
    regions=${LOCATION:-$(az policy assignment list \
      --query "[].parameters.listOfAllowedLocations.value[]" -o tsv 2> /dev/null | sort -u)}
    [ -n "$regions" ] || regions="francecentral spaincentral westeurope northeurope swedencentral"
    TF_VAR_location=""
    for region in $regions; do
      echo "   $region ..."
      available=$(az vm list-skus -l "$region" --resource-type virtualMachines --size Standard_B2 \
        --query "[?length(restrictions)==\`0\`].name" -o tsv 2> /dev/null || true)
      for size in $SIZES; do
        if grep -qx "$size" <<< "$available"; then
          TF_VAR_location=$region
          TF_VAR_vm_size=$size
          break 2
        fi
      done
    done
    [ -n "$TF_VAR_location" ] || die "aucune machine disponible dans : $regions"
  fi
  export TF_VAR_location TF_VAR_vm_size
  say "Région : $TF_VAR_location, machine : $TF_VAR_vm_size"
}

# L'état Terraform est stocké dans Azure, pas sur le poste, et verrouillé pendant l'exécution.
init_state() {
  local account
  account="tf$(printf '%s' "$ARM_SUBSCRIPTION_ID" | sha256sum | cut -c1-20)"
  if ! az storage account show -g "$STATE_RG" -n "$account" > /dev/null 2>&1; then
    say "Création du stockage de l'état Terraform"
    local provider
    for provider in Microsoft.Storage Microsoft.Compute Microsoft.Network Microsoft.DevTestLab; do
      az provider register -n "$provider" --wait
    done
    az group create -n "$STATE_RG" -l "$TF_VAR_location" -o none
    az storage account create -g "$STATE_RG" -n "$account" -l "$TF_VAR_location" \
      --sku Standard_LRS --min-tls-version TLS1_2 --allow-blob-public-access false -o none
  fi
  ARM_ACCESS_KEY=$(az storage account keys list -g "$STATE_RG" -n "$account" --query "[0].value" -o tsv)
  export ARM_ACCESS_KEY
  az storage container create --account-name "$account" --account-key "$ARM_ACCESS_KEY" -n tfstate -o none
  terraform init -input=false -reconfigure \
    -backend-config="storage_account_name=$account" \
    -backend-config="container_name=tfstate" \
    -backend-config="key=taskflow.tfstate" > /dev/null
}

# Exécute une commande sur le serveur via Azure (le port SSH reste fermé) et renvoie sa sortie.
on_vm() {
  local answer
  answer=$(az vm run-command invoke -g "$RG" -n "$VM" --command-id RunShellScript \
    --scripts "$1 | gzip -9 | base64 -w0 | sed 's/^/RESULT:/'" --query "value[0].message" -o tsv)
  answer=$(sed -n 's/^RESULT://p' <<< "$answer")
  [ -n "$answer" ] || return 1
  base64 -d <<< "$answer" | gunzip
}

up() {
  load_config
  check_github
  choose_location
  init_state
  say "Terraform crée l'infrastructure"
  terraform apply -input=false -auto-approve
  local host kubeconfig
  host=$(terraform output -raw host)

  say "Le serveur installe K3s et la supervision (quelques minutes)"
  kubeconfig=""
  for _ in $(seq 20); do
    kubeconfig=$(on_vm "cloud-init status --wait > /dev/null; /usr/local/bin/deployer-kubeconfig" || true)
    grep -q '^kind: Config' <<< "$kubeconfig" && break
    sleep 15
  done
  grep -q '^kind: Config' <<< "$kubeconfig" || die "K3s ne répond pas. Relancez bash infra.sh up"

  say "GitHub reçoit l'accès au serveur"
  gh secret set KUBE_CONFIG --repo "$REPO" <<< "$kubeconfig"
  gh variable set APP_HOST --repo "$REPO" --body "$host"
  gh workflow run ci-cd.yml --repo "$REPO" --ref main
  info
  say "Déploiement lancé. Suivez-le ici : https://github.com/$REPO/actions"
}

down() {
  load_config
  choose_location
  init_state
  say "Destruction de l'infrastructure"
  terraform destroy -input=false -auto-approve
}

info() {
  local host
  host=$(terraform output -raw host)
  cat <<EOF

Production : https://$host/
Recette    : https://$host/recette/
Dev        : https://$host/dev/
Grafana    : https://$host/grafana   (utilisateur : admin, mot de passe : $(terraform output -raw grafana_password))
EOF
}

admin() {
  local host
  host=$(terraform output -raw host)
  umask 077
  mkdir -p ~/.kube
  on_vm "cat /etc/rancher/k3s/k3s.yaml" | sed "s#https://127.0.0.1:6443#https://$host:6443#" > ~/.kube/config
  kubectl get nodes
}

with_state() {
  load_config
  choose_location
  init_state
  "$1"
}

case "${1:-}" in
  up) up ;;
  down) down ;;
  recreate) down; up ;;
  stop) az vm deallocate -g "$RG" -n "$VM" && say "Serveur éteint" ;;
  start) az vm start -g "$RG" -n "$VM" && say "Serveur allumé : attendez 3 minutes" ;;
  info) with_state info ;;
  admin) with_state admin ;;
  *) sed -n '2,10p' infra.sh; exit 1 ;;
esac
