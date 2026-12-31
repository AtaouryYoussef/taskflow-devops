# Mémoire du projet TaskFlow

À lire avant toute modification, par l'étudiant ou par un assistant IA. Le fonctionnement détaillé est dans `ARCHITECTURE.md`.

**Pour reprendre dans une nouvelle conversation :** joindre `SKILLS.md` et `ARCHITECTURE.md`, puis écrire « Lis ces deux fichiers avant de commencer ».

## Contexte

- Projet DevOps individuel, EMSI, décembre 2026. Encadrant : Said WAHID.
- Évaluation : pipeline et IaC 35 %, cloud et monitoring 30 %, soutenance 15 %, sécurité 10 %, documentation 10 %.
- L'étudiant doit pouvoir expliquer chaque fichier : préférer la solution la plus simple.
- Langue : explications en darija (lettres latines), documents et code en français.
- Poste : Windows et VS Code (pas IntelliJ), sans Docker ni Maven installés : utiliser `.\mvnw.cmd`. Deux JDK sont présents ; `.vscode/settings.json` choisit le 21. Les commandes Azure se lancent dans Azure Cloud Shell.

## Règles à ne pas casser

1. Jamais de mot de passe, jeton ou `config.env` dans Git.
2. Jamais de modification directe sur `main` : branche `feature/...`, pull request, puis fusion.
3. Ne pas ajouter de technologie sans une exigence du cahier des charges.
4. Ne rien changer à la main sur le serveur : modifier le code, puis relancer.
5. Garder les routes `/api/demo` désactivées en production.
6. Garder les scripts appelés avec `bash script.sh` : Windows perd le droit d'exécution.
7. Garder les noms des jobs « Tests et qualité », « Infrastructure et secrets » et « Image Docker » : la protection de `main` les attend.
8. Ne jamais écrire « testé » sans l'avoir vraiment exécuté.

## Recettes

**Modifier l'application**
1. `git switch main`, `git pull`, puis `git switch -c feature/nom`.
2. Changer le code et ajouter un test.
3. Lancer les tests dans le terminal VS Code : `.\mvnw.cmd verify`.
4. Commit, push, pull request, fusion, puis validation de la production.

**Ajouter une colonne à la table `tasks`**
1. Modifier `Task.java` et `k8s/base/schema.sql`.
2. `schema.sql` ne s'exécute qu'à la création de la base. Sur une base existante, ajouter la colonne avec `ALTER TABLE` ou recréer l'environnement, ce qui efface les données. Sinon, l'application refuse de démarrer.

**Ajouter une variable**
1. La lire dans `application.yml` avec une valeur par défaut.
2. L'ajouter dans les trois fichiers `k8s/overlays/*/kustomization.yaml`.

**Ajouter une alerte**
1. L'écrire dans `infra/platform/alerts.yaml`, avec un test dans `alerts-test.yaml`.
2. Fusionner, puis `bash infra.sh up`.

**Attention :** toute modification dans `infra/platform` ou `cloud-init.yaml.tftpl` fait recréer la machine. Les tâches enregistrées sont effacées.

## Vérifier que tout fonctionne

| Quand | Où | Quoi |
|---|---|---|
| Avant un commit | Terminal VS Code | `.\mvnw.cmd verify` : 9 tests, `BUILD SUCCESS` |
| Après un push | GitHub > Actions | Tous les jobs en vert |
| Après un déploiement | Cloud Shell | `bash scripts/verifier.sh` : `0 KO` |
| Avant la soutenance | Cloud Shell | Les quatre tests de `tester-alertes.sh`, un rollback, un `recreate` |

## État d'avancement

Mettre à jour cette liste à chaque étape.

- [x] Code de l'application, 9 tests réussis (exécutés avec Spring Boot 3.5.6)
- [x] Essai avec une vraie base PostgreSQL
- [x] Trois alertes sur cinq testées avec promtool
- [x] Fichiers Terraform, Kubernetes et pipeline écrits ; syntaxe contrôlée seulement
- [x] Application lancée sur le PC et 9 tests réussis avec Spring Boot 3.5.16
- [x] 9 tests réussis avec Spring Boot 4.1.4, aucune faille critique dans l'image
- [ ] Dépôt GitHub créé, premier pipeline vert
- [ ] SonarQube Cloud connecté
- [ ] Compte Azure for Students actif
- [ ] `bash infra.sh up` réussi
- [ ] Production validée, `verifier.sh` à 0 KO
- [ ] Alertes, montée en charge et rollback démontrés, captures prises
- [ ] `bash infra.sh recreate` réussi, durée notée
- [ ] Rapport complété, soutenance répétée

## Journal

| Date | Changement | Raison |
|---|---|---|
| 28/12/2026 | Choix de la stack, retrait d'Ansible et de Gitleaks | Réduire le nombre d'outils |
| 31/12/2026 | Création du projet complet | Première version |
| 31/12/2026 | Ajout de `verifier.sh`, `ARCHITECTURE.md`, `SKILLS.md` | Contrôler le projet et garder la mémoire |
| 31/12/2026 | Réglages VS Code et Maven Wrapper | L'étudiant n'utilise pas IntelliJ |
| 31/12/2026 | Trivy lancé avec `--offline-scan` | Maven Central bloquait les machines de GitHub (erreur 429) |
| 31/12/2026 | Passage de Spring Boot 3.5.16 à 4.1.4 | Trivy a trouvé CVE-2026-47884, CVE-2026-47890 et CVE-2026-59313 dans Spring MVC 6.2 |
| 31/12/2026 | Image construite sans attestation | Le registre GitHub refusait la première publication (`denied`) |
