# Rapport de projet DevOps — TaskFlow

> Brouillon à relire et à compléter : ajoutez vos captures d'écran, vos mesures et vos difficultés aux endroits marqués **À compléter**.

## 1. Contexte et problème

TaskFlow est une application Java Spring Boot de gestion de tâches. Déployée à la main, elle pose quatre problèmes : erreurs de manipulation, environnements différents, contrôles tardifs et aucune visibilité sur son état.

## 2. Solution

Une modification envoyée dans Git est testée, analysée, transformée en image Docker, scannée puis déployée sur Kubernetes. L'infrastructure est décrite en Terraform. Prometheus, Grafana et Loki surveillent le résultat. Le schéma d'architecture se trouve dans le `README.md`.

## 3. Réponse aux exigences

| Exigence | Réponse | Où regarder |
|---|---|---|
| CI-01 Déclenchement automatique | À chaque push et pull request | `ci-cd.yml` |
| CI-02 Tests et couverture | JUnit et JaCoCo, seuil de 70 % | job *Tests et qualité* |
| CI-03 Qualité | SonarQube Cloud, quality gate bloquante | job *Tests et qualité* |
| CI-04 Image versionnée | Étiquette = identifiant du commit | job *Image Docker* |
| CD-01 Validation manuelle | dev et recette automatiques, production approuvée | environnement `production` |
| CD-02 Rollback | `kubectl rollout undo`, durée affichée | `rollback.yml` |
| IaC-01, IaC-02 Provisionnement | Réseau, pare-feu, serveur, cluster, stockage | `infra/` |
| IaC-03 Configuration | cloud-init au lieu d'Ansible (voir § 4) | `cloud-init.yaml.tftpl` |
| IaC-04, IaC-05 Bonnes pratiques | Deux modules, état distant verrouillé | `modules/`, `versions.tf` |
| Conteneurs | Image en deux étapes, non root, sans secret | `Dockerfile` |
| Orchestration | Deployment, Service, Ingress, ConfigMap, Secret | `k8s/base` |
| Scalabilité | HPA de 2 à 4 pods en production, trois sondes | `hpa.yaml`, `deployment.yaml` |
| Environnements | Trois namespaces isolés | `k8s/overlays` |
| Métriques, logs, alertes | Prometheus, Loki, Alertmanager (5 alertes) | `infra/platform` |
| Sécurité | SAST, secrets, scan d'image, RBAC, règles réseau, TLS | pipeline et `namespaces.yaml` |

## 4. Choix techniques

- **K3s plutôt qu'AKS.** Un vrai Kubernetes sur une seule machine, adapté au crédit étudiant. Limite : si la machine tombe, tout tombe.
- **Trois namespaces plutôt que trois clusters.** Isolation par droits, secrets, bases et règles réseau séparés, pour un coût unique.
- **cloud-init plutôt qu'Ansible.** Il n'y a qu'une machine, jamais modifiée à la main : on la détruit et on la recrée. Ansible deviendrait utile avec plusieurs serveurs durables.
- **PostgreSQL.** Plusieurs pods de l'application doivent partager les mêmes données.

## 5. Sécurité

Le pipeline échoue si un secret est trouvé dans le code ou si l'image contient une faille critique corrigeable. Le compte de déploiement ne peut pas lire le mot de passe de la base. Le port SSH est fermé. L'API Kubernetes (6443) reste ouverte sur Internet car les machines de GitHub changent d'adresse ; elle est protégée par jeton et TLS.

## 6. Résultats mesurés

| Indicateur | Objectif | Mesure |
|---|---|---|
| Disponibilité | 99,5 % | **À compléter** (Grafana) |
| Temps de réponse (95 %) | < 300 ms | **À compléter** (Grafana) |
| Délai de détection | < 5 min | **À compléter** (heure de l'e-mail) |
| Rollback | < 5 min | **À compléter** (résumé du workflow Rollback) |
| Recréation complète | Une commande | **À compléter** (durée de `bash infra.sh recreate`) |

**À compléter :** captures du pipeline, du tableau de bord, d'une alerte reçue et du rollback.

## 7. Limites et améliorations

- Une seule machine : pas de haute disponibilité. L'arrêt nocturne fait baisser la disponibilité affichée sur 24 h.
- Pas de sauvegarde de la base, et `recreate` efface les données.
- L'application n'a pas de comptes utilisateurs : toute personne qui a l'adresse peut modifier les tâches.

## 8. Difficultés rencontrées et bilan

**À compléter.**
