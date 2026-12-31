#!/usr/bin/env bash
# Déclenche une alerte en recette pour la démonstration.
#   bash scripts/tester-alertes.sh erreurs | lenteur | arret | charge
set -euo pipefail
host=$(gh variable get APP_HOST)
base="https://$host/recette"

send() { # adresse, nombre total de requêtes, requêtes en parallèle
  seq "$2" | xargs -P "$3" -I{} curl -s -o /dev/null --max-time 20 "$1"
}

case "${1:-}" in
  erreurs)
    echo "Erreurs 500 pendant 4 minutes : alerte TauxErreursEleve"
    end=$((SECONDS + 240))
    while [ $SECONDS -lt $end ]; do send "$base/api/demo/error" 10 5; sleep 1; done ;;
  lenteur)
    echo "Réponses de 800 ms pendant 5 minutes : alerte ReponseLente"
    end=$((SECONDS + 300))
    while [ $SECONDS -lt $end ]; do send "$base/api/demo/slow" 10 5; done ;;
  arret)
    echo "Application arrêtée 3 minutes : alerte ApplicationIndisponible (demande bash infra.sh admin)"
    trap 'kubectl -n recette scale deployment/taskflow --replicas=1' EXIT
    kubectl -n recette scale deployment/taskflow --replicas=0
    sleep 180 ;;
  charge)
    echo "Forte charge pendant 3 minutes : le HPA ajoute des pods (demande bash infra.sh admin)"
    end=$((SECONDS + 180))
    while [ $SECONDS -lt $end ]; do
      send "$base/api/tasks" 2000 60
      kubectl -n recette get hpa taskflow
    done ;;
  *) sed -n '2,3p' "$0"; exit 1 ;;
esac
