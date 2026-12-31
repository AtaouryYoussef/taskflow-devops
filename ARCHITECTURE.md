# Architecture de TaskFlow

Ce document explique comment le projet fonctionne et pourquoi il est fait ainsi. À mettre à jour à chaque changement de structure.

## Vue d'ensemble

```mermaid
flowchart TB
  dev[Développeur] -->|pull request| main[Branche main]
  main --> t[Tests et qualité]
  main --> i[Infrastructure et secrets]
  t & i --> img[Image Docker<br/>construite, scannée, publiée]
  img --> D[dev] --> R[recette] -->|validation manuelle| P[production]
  P --> mon[Prometheus et Loki]
  mon --> gr[Grafana]
  mon -->|alerte par e-mail| dev
```

## 1. Application

| Élément | Choix |
|---|---|
| Langage | Java 21, Spring Boot 4.1.4 |
| Port 8080 | Page web et API, exposées sur Internet |
| Port 8081 | Santé et métriques, visibles seulement dans le cluster |
| Base | H2 en mémoire sur le PC et dans les tests, PostgreSQL 17 dans Kubernetes |

| Adresse | Rôle |
|---|---|
| `GET /api/tasks` | Lister les tâches |
| `POST /api/tasks` | Créer une tâche |
| `PATCH /api/tasks/{id}` | Changer le statut |
| `DELETE /api/tasks/{id}` | Supprimer |
| `GET /api/info` | Environnement, version et pod qui répond |
| `GET /api/demo/error`, `/api/demo/slow` | Provoquer une alerte (absentes en production) |

Chemin d'une requête : navigateur → Traefik (HTTPS) → Service → pod → `TaskController` → `TaskService` → `TaskRepository` → PostgreSQL.

### Réglages par variables d'environnement

| Variable | Rôle | Vient de |
|---|---|---|
| `APP_ENVIRONMENT`, `CONTEXT_PATH`, `APP_DEMO_ENABLED` | Différences entre environnements | `k8s/overlays/<env>` |
| `DB_URL`, `DB_DDL_AUTO` | Connexion à la base | `k8s/overlays/<env>` |
| `DB_USER`, `DB_PASSWORD` | Identifiants de la base | Secret `taskflow-db`, créé par Terraform |
| `APP_VERSION` | Identifiant du commit | Inscrit dans l'image à la construction |

## 2. Pipeline

| Étape | Bloque si |
|---|---|
| Tests et qualité | Un test échoue, couverture sous 70 %, quality gate rouge |
| Infrastructure et secrets | Terraform ou Kubernetes invalide, test d'alerte en échec, secret trouvé dans le code |
| Image Docker | Faille critique ayant un correctif |
| Dev, puis recette | La nouvelle version ne répond pas depuis Internet : retour arrière automatique |
| Production | Personne n'a validé |

Sur une branche, l'image est construite et scannée mais pas publiée. Seule `main` déploie.

## 3. Infrastructure

Terraform crée un groupe de ressources, un réseau, un pare-feu, une adresse IP avec nom DNS et une machine Ubuntu. Au premier démarrage, cloud-init installe K3s. K3s applique ensuite les fichiers de `infra/platform` : namespaces, droits, HTTPS, supervision.

- **Ports ouverts :** 80, 443 et 6443 (API Kubernetes). SSH reste fermé ; les scripts passent par Azure.
- **État Terraform :** dans un compte de stockage Azure, verrouillé pendant l'exécution.
- **Économie :** arrêt automatique à 23 h.

## 4. Kubernetes

| Namespace | Contenu |
|---|---|
| `dev` | TaskFlow (1 à 2 pods) et PostgreSQL, adresse `/dev` |
| `recette` | TaskFlow (1 à 2 pods) et PostgreSQL, adresse `/recette` |
| `production` | TaskFlow (2 à 4 pods) et PostgreSQL, adresse `/` |
| `monitoring` | Prometheus, Grafana (`/grafana`), Alertmanager, Loki, Alloy |
| `deploy` | Compte limité utilisé par GitHub Actions |
| `kube-system` | Traefik et composants de K3s |

`k8s/base` contient ce qui est commun ; `k8s/overlays` ne contient que les différences.

## 5. Supervision

Prometheus lit `/actuator/prometheus` toutes les 15 secondes. Alloy envoie les logs à Loki, qui les garde 72 heures.

| Alerte | Condition |
|---|---|
| `ApplicationIndisponible` | Aucun pod disponible pendant 1 minute |
| `TauxErreursEleve` | Plus de 5 % d'erreurs pendant 1 minute |
| `ReponseLente` | 95 % des réponses au-dessus de 300 ms pendant 2 minutes |
| `PodRedemarreEnBoucle` | Plus de 2 redémarrages en 10 minutes |
| `MemoireServeurSaturee` | Plus de 90 % de mémoire pendant 5 minutes |

## 6. Sécurité

- Aucun mot de passe dans Git : Terraform les génère, GitHub et Kubernetes les stockent.
- Conteneurs de l'application et de la base sans utilisateur root.
- Le trafic réseau est bloqué par défaut ; seuls les échanges nécessaires sont autorisés.
- Le compte du pipeline ne peut pas lire le mot de passe de la base.

## 7. Décisions

| Décision | Raison | Limite acceptée |
|---|---|---|
| K3s sur une machine, pas AKS | Coût et simplicité | Pas de haute disponibilité |
| Trois namespaces, pas trois clusters | Une seule machine à payer | Machine partagée |
| cloud-init, pas Ansible | Une machine recréée, jamais modifiée à la main | L'exigence IaC-03 demande une justification |
| Spring Boot 4.1, pas 3.5 | Trois failles critiques de Spring MVC corrigées seulement en version 7 du framework | Migration du test d'intégration |
| PostgreSQL | Les pods partagent les mêmes données | Pas de sauvegarde |
| API Kubernetes ouverte | Les machines de GitHub changent d'adresse | Protégée par jeton et TLS |
