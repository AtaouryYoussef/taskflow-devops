#!/usr/bin/env bash
# Vérifie tout le projet et affiche OK ou KO pour chaque point.
# À lancer dans Azure Cloud Shell, après "bash infra.sh admin" :
#   bash scripts/verifier.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

ok=0
ko=0
check() { # nom du test, résultat obtenu, texte attendu dans le résultat
  if [[ "$2" == *"$3"* ]]; then
    printf 'OK   %s\n' "$1"
    ok=$((ok + 1))
  else
    printf 'KO   %s\n       attendu : %s\n       obtenu  : %s\n' "$1" "$3" "${2:0:200}"
    ko=$((ko + 1))
  fi
}
body() { curl -s --max-time 20 "$@" 2> /dev/null; }
code() { curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$@" 2> /dev/null; }
service() { kubectl get --raw "/api/v1/namespaces/monitoring/services/$1" 2>&1; }

host=$(gh variable get APP_HOST 2> /dev/null)
if [ -z "$host" ]; then
  echo "Adresse du serveur introuvable. Faites d'abord : gh auth login, puis cd infra && bash infra.sh up"
  exit 1
fi
base="https://$host"

echo "--- GitHub"
check "Le dernier pipeline de main a réussi" \
  "$(gh run list --workflow ci-cd.yml --branch main --limit 1 --json conclusion -q '.[0].conclusion' 2>&1)" "success"
check "Le fichier de mots de passe n'est pas dans Git" "[$(git ls-files infra/config.env)]" "[]"

echo "--- Application"
check "Développement répond" "$(body "$base/dev/api/info")" '"environment":"dev"'
check "Recette répond" "$(body "$base/recette/api/info")" '"environment":"recette"'
check "Production répond" "$(body "$base/api/info")" '"environment":"production"'
check "HTTP est redirigé vers HTTPS" "$(curl -s -o /dev/null -w '%{redirect_url}' --max-time 20 "http://$host/")" "https://"
created=$(body -X POST -H 'Content-Type: application/json' -d '{"title":"Test automatique"}' "$base/recette/api/tasks")
check "Créer une tâche en recette" "$created" '"status":"A_FAIRE"'
id=$(sed -n 's/.*"id":\([0-9]*\).*/\1/p' <<< "$created")
check "Supprimer cette tâche" "$(code -X DELETE "$base/recette/api/tasks/${id:-0}")" "204"

echo "--- Sécurité"
check "Routes de démonstration absentes en production" "$(code "$base/api/demo/error")" "404"
check "Métriques invisibles depuis Internet" "$(code "$base/actuator/prometheus")" "404"
check "Le pipeline ne peut pas lire le mot de passe de la base" \
  "[$(kubectl auth can-i get secret/taskflow-db -n production --as=system:serviceaccount:deploy:deployer 2> /dev/null)]" "[no]"

echo "--- Kubernetes"
for env in dev recette production; do
  check "Application prête en $env" \
    "$(kubectl -n "$env" get deployment taskflow -o jsonpath='{.status.conditions[?(@.type=="Available")].status}' 2>&1)" "True"
  check "Le HPA mesure le CPU en $env" \
    "$(kubectl -n "$env" get hpa taskflow -o jsonpath='{.status.conditions[?(@.type=="ScalingActive")].status}' 2>&1)" "True"
done

echo "--- Supervision"
check "Prometheus lit la production" \
  "$(service 'monitoring-prometheus:9090/proxy/api/v1/query?query=max(up%7Bservice%3D%22taskflow%22%2Cnamespace%3D%22production%22%7D)')" ',"1"]'
check "Les alertes sont chargées" "$(service 'monitoring-prometheus:9090/proxy/api/v1/rules' | grep -o ApplicationIndisponible | head -1)" "ApplicationIndisponible"
check "Loki reçoit les logs" "$(service 'loki:3100/proxy/loki/api/v1/label/namespace/values')" "production"
check "Grafana répond" "$(code "$base/grafana/login")" "200"

printf '\n%d OK, %d KO\n' "$ok" "$ko"
[ "$ko" -eq 0 ]
