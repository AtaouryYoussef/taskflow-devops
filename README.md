# TaskFlow — projet DevOps

Application Java Spring Boot de gestion de tâches, testée, construite, scannée, déployée et surveillée automatiquement.

## Architecture

```mermaid
flowchart LR
  dev[Développeur] -->|git push| gh[GitHub]
  gh --> ci[GitHub Actions<br/>tests, SonarQube, Trivy]
  ci -->|image Docker| reg[GitHub Container Registry]
  ci -->|kubectl apply| k3s
  tf[Terraform] -->|crée| vm
  subgraph vm[Machine virtuelle Azure]
    subgraph k3s[Kubernetes K3s]
      traefik[Traefik HTTPS] --> d[dev]
      traefik --> r[recette]
      traefik --> p[production]
      d & r & p --> prom[Prometheus]
      d & r & p --> loki[Loki]
      prom --> graf[Grafana]
      loki --> graf
      prom --> am[Alertmanager]
    end
  end
  reg --> k3s
  am -->|e-mail| dev
```

Chaque environnement (`dev`, `recette`, `production`) est un namespace séparé avec sa propre base PostgreSQL, ses secrets et ses règles réseau.

## Contenu du dépôt

| Dossier | Rôle |
|---|---|
| `src/`, `pom.xml` | Application et tests |
| `Dockerfile` | Image légère, utilisateur non root |
| `.github/workflows/` | Pipeline CI/CD, déploiement, rollback |
| `k8s/` | Manifestes Kubernetes : `base` commune, `overlays` par environnement |
| `infra/` | Terraform : modules réseau et serveur, supervision, alertes |
| `scripts/` | Réglage de GitHub, test des alertes, vérification complète |
| `docs/RAPPORT.md` | Rapport du projet |
| `ARCHITECTURE.md` | Fonctionnement détaillé et choix techniques |
| `SKILLS.md` | Mémoire du projet : règles, recettes, état d'avancement |

## Installation

### 1. En local

Il faut un JDK 21. Ouvrir le dossier dans VS Code avec l'extension *Extension Pack for Java*, puis appuyer sur F5. Sans éditeur : `./mvnw spring-boot:run` (`.\mvnw.cmd spring-boot:run` sous Windows). Les tests se lancent avec `./mvnw verify`. L'application répond sur <http://localhost:8080>. La base H2 est en mémoire : rien à installer.

### 2. GitHub

Créer un dépôt **public** vide nommé `taskflow-devops`, puis pousser le projet sur la branche `main`. Le pipeline démarre seul. Les déploiements restent ignorés tant que le serveur n'existe pas.

### 3. SonarQube Cloud

1. Se connecter à <https://sonarcloud.io> avec GitHub et importer le dépôt.
2. Dans *Administration > Analysis Method*, désactiver *Automatic Analysis*.
3. Dans GitHub, *Settings > Secrets and variables > Actions* : créer le secret `SONAR_TOKEN` et les variables `SONAR_ORGANIZATION` et `SONAR_PROJECT_KEY`.

### 4. Azure

Dans Azure Cloud Shell (Bash) :

```bash
gh auth login
gh repo clone taskflow-devops
cd taskflow-devops
bash scripts/github-setup.sh      # une seule fois
cd infra
cp config.env.example config.env
nano config.env                   # adresse e-mail, mot de passe d'application Gmail
bash infra.sh up
```

Valider ensuite la production dans l'onglet *Actions* de GitHub (*Review deployments*).

## Utilisation

| Besoin | Commande |
|---|---|
| Créer tout | `bash infra.sh up` |
| Détruire puis recréer tout | `bash infra.sh recreate` |
| Éteindre / rallumer | `bash infra.sh stop` / `bash infra.sh start` |
| Adresses et mot de passe Grafana | `bash infra.sh info` |
| Accès `kubectl` administrateur | `bash infra.sh admin` |
| Tester une alerte | `bash scripts/tester-alertes.sh erreurs` |
| Vérifier tout le projet | `bash scripts/verifier.sh` |
| Revenir à la version précédente | GitHub > Actions > Rollback |

Le serveur s'éteint seul à 23 h pour économiser le crédit Azure.

## Stratégie de branches

`main` est protégée. Chaque modification part d'une branche `feature/...`, passe par une pull request et n'est fusionnée que si les tests, les scans et la construction de l'image réussissent.
