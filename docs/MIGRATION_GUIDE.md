# Guide de Migration GitLab CI vers Jenkins

## Spring Batch DevSecOps - Migration Complete

**Date:** 2026-02-26  
**Version:** 2.0.0  
**Compatibilite:** OVH Cloud, Secteur Public (GIP MDS)  
**Architecture:** 100% locale, dockerisee, budget 0

---

## Table des Matieres

1. [Analyse de l'existant](#1-analyse-de-lexistant)
2. [Pre-requis](#2-pre-requis)
3. [Installation Jenkins](#3-installation-jenkins)
4. [Migration Pipeline](#4-migration-pipeline)
5. [Elasticsearch & Kibana](#5-elasticsearch--kibana)
6. [Validation](#6-validation)
7. [Suppression GitLab CI](#7-suppression-gitlab-ci)
8. [Rollback](#8-rollback)
9. [Architecture Finale](#9-architecture-finale)
10. [Troubleshooting](#10-troubleshooting)

---

## 1. Analyse de l'existant

### Pipeline GitLab CI (.gitlab-ci.yml) - 10 stages

| Stage GitLab           | Equivalent Jenkins         | Outils              |
|------------------------|---------------------------|----------------------|
| `build`                | `Build Maven`             | Maven, JDK 17       |
| `test` (unit)          | `Tests Unitaires`         | JUnit, JaCoCo       |
| `test` (integration)   | `Tests Integration`       | Maven verify         |
| `sonar` (analysis)     | `SonarQube Analysis`      | SonarQube Scanner    |
| `sonar` (quality-gate) | `Quality Gate`            | SonarQube API        |
| `semgrep`              | `Semgrep SAST`            | Semgrep              |
| `dependency-check`     | `OWASP Dependency Check`  | OWASP DC Maven       |
| `docker-build`         | `Docker Build`            | Docker               |
| `trivy-scan`           | `Trivy Scan`              | Trivy                |
| `gitleaks`             | `Gitleaks Scan`           | Gitleaks             |
| `ai-review`            | `Claude AI Review`        | Claude API           |
| `generate-architecture-doc` | `Generate Architecture Doc` | Claude API   |

### Variables migrees

| Variable GitLab        | Variable Jenkins           |
|------------------------|---------------------------|
| `$CI_COMMIT_SHA`       | `${env.GIT_COMMIT}`       |
| `$CI_PIPELINE_ID`      | `${env.BUILD_NUMBER}`     |
| `$SONAR_HOST_URL`      | `${SONAR_HOST_URL}`       |
| `$SONAR_LOGIN`         | `credentials('sonarqube-token')` |
| `$CLAUDE_API_KEY`      | `credentials('claude-api-key')` |

### Ajouts dans Jenkins (non presents dans GitLab CI)

- **Stage Index Results:** Indexation Elasticsearch automatique
- **Blocage pipeline:** Quality Gate FAILED, secrets detectes, vulns CRITICAL
- **Elasticsearch:** Indexation temps reel des resultats
- **Kibana:** Dashboards de visualisation

---

## 2. Pre-requis

### Systeme

```bash
# Docker & Docker Compose
docker --version        # >= 20.x
docker compose version  # >= 2.x

# Memoire disponible
free -h                 # Recommande: >= 8 Go RAM

# Espace disque
df -h                   # Recommande: >= 20 Go libre

# vm.max_map_count (requis par Elasticsearch)
sudo sysctl -w vm.max_map_count=262144
echo "vm.max_map_count=262144" | sudo tee -a /etc/sysctl.conf
```

### Ports necessaires

| Service         | Port  | Usage                    |
|----------------|-------|--------------------------|
| Spring Batch   | 8080  | Application              |
| Jenkins        | 8082  | Interface CI/CD          |
| Jenkins Agent  | 50000 | Communication agents     |
| SonarQube      | 9000  | Analyse qualite          |
| Elasticsearch  | 9200  | API REST                 |
| Elasticsearch  | 9300  | Transport interne        |
| Kibana         | 5601  | Dashboards               |
| PostgreSQL     | 5432  | Base SonarQube (interne) |

---

## 3. Installation Jenkins

### Etape 3.1 - Configuration systeme

```bash
# Augmenter vm.max_map_count pour Elasticsearch
sudo sysctl -w vm.max_map_count=262144

# Verifier les ports libres
for port in 8080 8082 9000 9200 5601 50000; do
    if lsof -i :$port > /dev/null 2>&1; then
        echo "ATTENTION: Port $port deja utilise!"
    else
        echo "Port $port: OK"
    fi
done
```

### Etape 3.2 - Demarrer l'infrastructure

```bash
# Cloner/acceder au projet
cd spring-batch-devsecops

# Demarrer tous les services
docker compose up -d

# Verifier le statut
docker compose ps

# Suivre les logs Jenkins
docker compose logs -f jenkins
```

### Etape 3.3 - Configuration initiale Jenkins

```bash
# 1. Acceder a Jenkins: http://localhost:8082

# 2. Recuperer le mot de passe initial (si setup wizard actif)
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword

# 3. Installer les plugins recommandes + ceux listes dans jenkins/plugins.txt

# 4. Configurer les credentials:
#    - Manage Jenkins > Credentials > Global
#    - Ajouter: sonarqube-token (type: Secret text, valeur: admin)
#    - Ajouter: claude-api-key (type: Secret text, valeur: votre cle API)
```

### Etape 3.4 - Configurer les outils Jenkins

```
Manage Jenkins > Tools:
  - JDK: JDK-17 (auto-install)
  - Maven: Maven-3.9 (auto-install version 3.9.6)

Manage Jenkins > System:
  - SonarQube servers:
    - Name: SonarQube-Local
    - URL: http://sonarqube:9000
    - Token: (selectionner credential sonarqube-token)
```

### Etape 3.5 - Creer le job Pipeline

```
New Item > Pipeline:
  - Nom: spring-batch-devsecops
  - Type: Pipeline
  - Definition: Pipeline script from SCM
  - SCM: Git
  - Repository URL: (votre URL git)
  - Branch: */main
  - Script Path: Jenkinsfile
  - Enregistrer
```

---

## 4. Migration Pipeline

### Correspondance des stages

Le Jenkinsfile reproduit fidelement les 10 stages de `.gitlab-ci.yml` et ajoute:

1. **Quality Gate bloquant** - Arrete le pipeline si SonarQube echoue
2. **Gitleaks bloquant** - Arrete le pipeline si des secrets sont detectes
3. **Indexation Elasticsearch** - Indexe automatiquement les resultats
4. **Post-actions** - Cleanup, archivage, notifications

### Bloqueurs de pipeline

| Condition                      | Action          | Stage          |
|-------------------------------|-----------------|----------------|
| Quality Gate != OK            | `error` (FAIL)  | Quality Gate   |
| Secrets detectes par Gitleaks | `error` (FAIL)  | Gitleaks Scan  |
| Vulnerabilites CRITICAL Trivy | `unstable`      | Trivy Scan     |

### Execution

```bash
# Lancer manuellement depuis Jenkins UI
# http://localhost:8082/job/spring-batch-devsecops/build

# Ou configurer le SCM polling (toutes les 5 minutes)
# Le Jenkinsfile inclut deja: triggers { scm('H/5 * * * *') }
```

---

## 5. Elasticsearch & Kibana

### Indexation automatique

#### Depuis Spring Batch (code Java)

Le `ElasticsearchJobExecutionListener` indexe automatiquement apres chaque execution de job:

- Index: `batch-job-executions`
- Champs: jobName, executionId, startTime, endTime, durationMs, status, readCount, writeCount, skipCount, errors

#### Depuis Jenkins Pipeline

Le script `jenkins-es-index.sh` indexe:

- Index: `jenkins-builds-*` - Statut builds
- Index: `security-scans-*` - Resultats Semgrep, OWASP, Trivy, Gitleaks
- Index: `security-alerts-*` - Alertes securite

### Configuration Kibana

```bash
# Apres demarrage de l'infrastructure
bash scripts/setup-kibana-dashboards.sh
```

Dashboards disponibles sur http://localhost:5601:

| Dashboard                    | Description                          |
|------------------------------|--------------------------------------|
| Batch Job Executions         | Historique des executions batch      |
| Batch Errors & Failures      | Suivi des erreurs batch              |
| Jenkins Pipeline Overview    | Vue d'ensemble pipeline CI/CD        |
| Security Vulnerabilities     | Tableau de bord securite             |

---

## 6. Validation

### Checklist de validation post-migration

```bash
# 1. Verifier tous les services
docker compose ps
# Tous doivent etre "Up (healthy)"

# 2. Tester Jenkins
curl -s http://localhost:8082/login | head -5

# 3. Tester SonarQube
curl -s http://localhost:9000/api/system/health

# 4. Tester Elasticsearch
curl -s http://localhost:9200/_cluster/health | jq .

# 5. Tester Kibana
curl -s http://localhost:5601/api/status | jq .status

# 6. Tester l'application Spring Batch
curl -s http://localhost:8080/actuator/health | jq .

# 7. Lancer le pipeline Jenkins
# => http://localhost:8082/job/spring-batch-devsecops/build

# 8. Verifier l'indexation Elasticsearch
curl -s "http://localhost:9200/jenkins-builds-*/_search?size=1" | jq .
curl -s "http://localhost:9200/batch-job-executions/_search?size=1" | jq .

# 9. Verifier les dashboards Kibana
# => http://localhost:5601/app/dashboards
```

---

## 7. Suppression GitLab CI

### Etape 7.1 - Verifier que Jenkins fonctionne

Executer au moins 3 builds Jenkins reussis avant de supprimer GitLab CI.

### Etape 7.2 - Desactiver la pipeline GitLab

```bash
# Option A: Renommer le fichier (reversible)
mv .gitlab-ci.yml .gitlab-ci.yml.disabled

# Option B: Desactiver dans GitLab UI
# Settings > CI/CD > General pipelines > Disable CI/CD
```

### Etape 7.3 - Supprimer definitivement

```bash
# Supprimer le fichier GitLab CI
rm .gitlab-ci.yml

# Supprimer le runner GitLab (plus necessaire)
rm -rf runner-config/

# Supprimer le backup (optionnel)
rm -f docker-compose.yml.gitlab-backup

# Commit
git add -A
git commit -m "chore: remove GitLab CI - migrated to Jenkins"
git push
```

### Etape 7.4 - Nettoyer les images Docker

```bash
# Supprimer l'image du runner GitLab
docker rmi gitlab/gitlab-runner:latest 2>/dev/null || true
```

---

## 8. Rollback

### En cas de probleme avec Jenkins

```bash
# 1. Restaurer docker-compose.yml original
cp docker-compose.yml.gitlab-backup docker-compose.yml

# 2. Restaurer .gitlab-ci.yml
git checkout HEAD -- .gitlab-ci.yml
# ou
mv .gitlab-ci.yml.disabled .gitlab-ci.yml

# 3. Redemarrer avec GitLab CI
docker compose down
docker compose up -d

# 4. Verifier
docker compose ps
```

### Points de restoration

| Fichier                          | Backup                              |
|----------------------------------|-------------------------------------|
| `docker-compose.yml`            | `docker-compose.yml.gitlab-backup`  |
| `.gitlab-ci.yml`                | Git history / `.gitlab-ci.yml.disabled` |
| `pom.xml`                       | Git history                         |
| `application.yml`               | Git history                         |

---

## 9. Architecture Finale

### Services Docker

```
+-------------------+     +-------------------+     +-------------------+
|  Spring Batch     |     |    Jenkins        |     |   SonarQube       |
|  :8080            |---->|    :8082          |---->|   :9000           |
|  (Application)    |     |    (CI/CD)        |     |   (Qualite)       |
+-------------------+     +-------------------+     +-------------------+
        |                         |                         |
        v                         v                         v
+-------------------+     +-------------------+     +-------------------+
|  Elasticsearch    |<----|  PostgreSQL       |     |   Kibana          |
|  :9200            |     |  :5432            |     |   :5601           |
|  (Indexation)     |     |  (BD SonarQube)   |     |   (Dashboards)    |
+-------------------+     +-------------------+     +-------------------+
```

### Flux de donnees

```
Code Push ──> Jenkins Pipeline
                  │
                  ├── Build Maven ──> JAR
                  ├── Tests (Unit + Integration)
                  ├── SonarQube Analysis ──> Quality Gate
                  ├── Semgrep SAST ──> Elasticsearch
                  ├── OWASP Check ──> Elasticsearch
                  ├── Gitleaks ──> Elasticsearch
                  ├── Docker Build ──> Image
                  ├── Trivy Scan ──> Elasticsearch
                  ├── Claude AI Review
                  └── Index Results ──> Elasticsearch ──> Kibana
```

---

## 10. Troubleshooting

### Jenkins ne demarre pas

```bash
# Verifier les logs
docker compose logs jenkins

# Verifier la memoire
docker stats jenkins

# Augmenter la memoire si necessaire
# Modifier JAVA_OPTS dans docker-compose.yml
```

### Elasticsearch "max virtual memory areas" error

```bash
sudo sysctl -w vm.max_map_count=262144
echo "vm.max_map_count=262144" | sudo tee -a /etc/sysctl.conf
```

### SonarQube ne se connecte pas a PostgreSQL

```bash
# Verifier que PostgreSQL est healthy
docker compose ps postgres-sonar

# Verifier les logs
docker compose logs postgres-sonar sonarqube
```

### Semgrep/Trivy/Gitleaks non installes dans Jenkins

```bash
# Option 1: Utiliser le Dockerfile custom Jenkins
docker compose build jenkins

# Option 2: Installer manuellement
docker exec -u root jenkins apt-get update && apt-get install -y python3-pip
docker exec -u root jenkins pip3 install semgrep
```

### Pipeline echoue au Quality Gate

```bash
# Verifier le statut SonarQube
curl -s -u admin:admin "http://localhost:9000/api/qualitygates/project_status?projectKey=spring-batch-devsecops" | jq .

# Voir les issues
curl -s -u admin:admin "http://localhost:9000/api/issues/search?projectKeys=spring-batch-devsecops" | jq '.issues | length'
```

---

## Annexe: Commandes utiles

```bash
# Demarrer l'infrastructure complete
docker compose up -d

# Arreter tout
docker compose down

# Arreter et supprimer les volumes
docker compose down -v

# Voir les logs en temps reel
docker compose logs -f

# Relancer uniquement Jenkins
docker compose restart jenkins

# Acceder au shell Jenkins
docker exec -it jenkins bash

# Verifier la sante de tous les services
for svc in spring-batch-app jenkins sonarqube elasticsearch kibana; do
    echo -n "$svc: "
    docker inspect --format='{{.State.Health.Status}}' $svc 2>/dev/null || echo "no healthcheck"
done
```
