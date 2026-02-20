# 🚀 Spring Batch DevSecOps - Guide Complet

## 📌 Vue d'ensemble

**Spring Batch DevSecOps** est une **plateforme de traitement batch** Enterprise prête pour la production, basée sur:

- **Spring Boot 3** + **Spring Batch** 
- **Pipeline DevSecOps locale 100% open source**
- **Orchestration Docker Compose**
- **Sécurité avancée** (SonarQube, Semgrep, OWASP, Trivy, Gitleaks)
- **CI/CD GitLab** complète
- **Code Review IA** (Claude API)
- **Architecture documentée** automatiquement

### ✨ Caractéristiques clés

✅ **Traitement batch robuste** - Lecture CSV, transformation, écriture DB  
✅ **Gestion d'erreurs avancée** - Retry, skip, compensation  
✅ **Auditabilité complète** - Trail d'exécution pour chaque item  
✅ **Tests intégrés** - JUnit 5, Spring Batch Test Utils  
✅ **Sécurité renforcée** - Analyse statique, scan CVE, leak secrets  
✅ **Performance optimisée** - Chunk processing, G1GC  
✅ **Scalabilité** - Compatible migration OVH/cloud future  

---

## 🎯 Cas d'usage

- ✅ Import/export données CSV
- ✅ ETL (Extract, Transform, Load)
- ✅ Synchronisation multi-systèmes
- ✅ Migrations de données
- ✅ Batch de rapports/facturation
- ✅ Nettoyage données périodique

---

## 📂 Structure du Projet

```
spring-batch-devsecops/
├── src/
│   ├── main/
│   │   ├── java/com/batch/
│   │   │   ├── Application.java                 # Point d'entrée
│   │   │   ├── config/
│   │   │   │   ├── BatchConfiguration.java      # Config globale
│   │   │   │   └── ProductBatchConfiguration.java # Job definition
│   │   │   ├── entity/
│   │   │   │   └── Product.java                 # Entité JPA
│   │   │   ├── repository/
│   │   │   │   └── ProductRepository.java       # Data access
│   │   │   ├── processor/
│   │   │   │   └── ProductItemProcessor.java    # Transformation
│   │   │   └── listener/
│   │   │       ├── ProductJobListener.java      # Job events
│   │   │       └── ProductSkipListener.java     # Skip handling
│   │   └── resources/
│   │       ├── application.yml                  # Config Spring
│   │       ├── application-test.yml
│   │       ├── db/
│   │       │   ├── schema.sql                   # DDL+migration
│   │       │   └── data.sql                     # Données init
│   │       └── data/
│   │           └── products.csv                 # CSV entrée
│   └── test/
│       ├── java/com/batch/
│       │   ├── ProductBatchIntegrationTest.java
│       │   ├── entity/ProductTest.java
│       │   └── processor/ProductItemProcessorTest.java
│       └── resources/
│           └── test-products.csv
├── docker/
│   ├── Dockerfile                     # Production (multi-stage)
│   ├── Dockerfile.simple              # Dev/test
│   └── .dockerignore
├── docker-compose.yml                 # Stack complet
├── .gitlab-ci.yml                     # Pipeline CI/CD
├── pom.xml                            # Maven dependencies
├── .gitignore
├── config/
│   ├── sonar/
│   │   └── sonar-project.properties   # SonarQube config
│   ├── semgrep/
│   │   ├── semgrep.yml
│   │   └── setup.sh
│   ├── owasp/
│   │   └── suppressions.xml
│   ├── trivy/
│   │   └── scan.sh
│   └── checkstyle/
│       └── checkstyle.xml
├── scripts/
│   ├── start-local.sh                 # Démarrage local
│   ├── run-batch-job.sh               # Exécution job
│   ├── claude_review.sh               # Code review IA
│   └── generate_architecture_doc.sh   # Doc architecture
├── docs/                              # Documentation
├── logs/                              # Logs runtime
├── data/                              # Données
└── README.md                          # Ce fichier

```

---

## 🔧 Installation & Configuration

### Prérequis

```bash
# Versions requises
- Java 17+ (Temurin recommandé)
- Maven 3.8+
- Docker 20.10+
- Docker Compose 2.0+ (ou docker compose)
- Git
```

### 1️⃣ Cloner le Projet

```bash
git clone https://github.com/your-org/spring-batch-devsecops.git
cd spring-batch-devsecops
```

### 2️⃣ Vérifier les Prérequis

```bash
java -version          # Vérifier Java 17+
mvn -v                 # Vérifier Maven
docker --version       # Vérifier Docker
docker-compose --version  # Vérifier Docker Compose
```

### 3️⃣ Compiler le Projet

```bash
# Build minimal (pas de tests)
mvn clean package -DskipTests

# Build complet (avec tests)
mvn clean package

# Build avec sonar
mvn clean package sonar:sonar \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.login=admin \
  -Dsonar.password=admin
```

---

## 🚀 Premier Démarrage Local

### Approche Simplifiée (Recommandée)

```bash
# Lancer tout en une commande
bash ./scripts/start-local.sh
```

Cela va:
1. ✅ Compiler le projet
2. ✅ Lancer les containers (App + SonarQube + Postgres)
3. ✅ Attendre le démarrage des services
4. ✅ Afficher les URLs d'accès

### Approche Manuelle

```bash
# 1. Compiler
mvn clean package -DskipTests

# 2. Lancer les services
docker-compose up -d

# 3. Attendre ~30s que tout soit prêt
sleep 30

# 4. Vérifier la santé
curl http://localhost:8080/actuator/health
curl http://localhost:9000/api/system/health
```

### 📍 Accéder aux Services

| Service | URL | Credentials |
|---------|-----|------------|
| **Spring Batch App** | http://localhost:8080 | - |
| **Actuator Health** | http://localhost:8080/actuator/health | - |
| **H2 Console** | http://localhost:8080/h2-console | sa / (empty) |
| **SonarQube** | http://localhost:9000 | admin / admin |
| **API Metrics** | http://localhost:8080/actuator/metrics | - |

---

## 🔄 Exécuter le Batch

### Via Script

```bash
# Lancer le job (simple)
bash ./scripts/run-batch-job.sh

# Lancer avec paramètres
bash ./scripts/run-batch-job.sh productImportJob
```

### Via Docker

```bash
# Exécuter dans le container
docker-compose exec spring-batch-app java -jar app.jar \
  --spring.batch.job.names=productImportJob

# Attacher le container interactif
docker-compose exec -it spring-batch-app sh
```

### Via Maven

```bash
# Build + exécution
mvn spring-boot:run
```

### Via Java Direct

```bash
# Exécuter le JAR
java -Dspring.batch.job.names=productImportJob \
     -jar target/spring-batch-devsecops-1.0.0.jar
```

### 📊 Vérifier l'Exécution

```bash
# Console H2
# URL: http://localhost:8080/h2-console
# Requête: SELECT * FROM products;

# Logs
tail -f logs/*.log

# Actuator metrics
curl http://localhost:8080/actuator/metrics

# Job execution history (SonarQube)
# http://localhost:9000 → Projects → Metrics
```

---

## 🛡️ Pipeline DevSecOps Complète

### Architecture Pipeline

```
BUILD → TEST → SONAR → SEMGREP → OWASP → DOCKER → TRIVY → GITLEAKS → AI-REVIEW → ARCH-DOC
```

### 🔍 Étapes Détaillées

#### 1. **BUILD**
```bash
# Maven compilation
mvn clean package -DskipTests
```

#### 2. **UNIT & INTEGRATION TESTS**
```bash
# Tests JUnit 5 + Spring Batch TestUtils
mvn test
mvn verify
```

#### 3. **SONARQUBE ANALYSIS**
```bash
mvn sonar:sonar \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.login=admin \
  -Dsonar.password=admin
```

**Quality Gates vérifient:**
- ✅ Couverture: > 80%
- ✅ Code smells: 0
- ✅ Vulnérabilités: 0
- ✅ Security hotspots: reviewed

#### 4. **SAST ANALYSIS (Semgrep)**
```bash
# Analyse statique pour vulnérabilités
semgrep --config=p/java \
        --config=p/security-audit \
        --config=p/owasp-top-ten \
        src/
```

**Détecte:**
- SQL Injection
- XSS, CSRF
- Hardcoded credentials
- Weak encryption

#### 5. **DEPENDENCY CHECK (OWASP)**
```bash
# Scan des dépendances Maven pour CVE
mvn org.owasp:dependency-check-maven:check \
    -DfailBuildOnCVSS=7
```

**Configuration:**
- ⛔ Échoue si CVSS >= 7
- 📋 Rapport JSON généré
- 🔕 Suppressions possibles (config/owasp/suppressions.xml)

#### 6. **DOCKER IMAGE BUILD**
```bash
# Build multi-stage optimisé
docker build -f docker/Dockerfile \
             -t spring-batch-devsecops:latest .
```

**Optimisations:**
- Eclipse Temurin 17 basé Alpine
- Multi-stage (build minimal)
- Utilisateur non-root
- Healthcheck configuré

#### 7. **TRIVY IMAGE SCANNING**
```bash
# Scan image Docker pour vulnérabilités
trivy image --severity HIGH,CRITICAL \
            spring-batch-devsecops:latest
```

**Fait:**
- ✅ Scan OS packages
- ✅ Scan dépendances app
- ✅ Détecte CVE de l'image

#### 8. **GITLEAKS (Secrets Scan)**
```bash
# Détecte secrets en Git
gitleaks detect --source . --report-format json
```

**Patterns détectés:**
- API keys
- Passwords hardcodées
- Tokens OAuth
- Credentials AWS/Azure

#### 9. **AI CODE REVIEW (Claude)**
```bash
# Review assistée IA
export CLAUDE_API_KEY="sk-..."
bash ./scripts/claude_review.sh
```

**Analyse:**
- 🔍 Maintenabilité
- ⚡ Performance
- 🔐 Sécurité
- 🏗️ Architecture
- 🧪 Tests

**Génère:** `REVIEW_REPORT.md`

#### 10. **ARCHITECTURE DOCUMENTATION**
```bash
# Documentation d'architecture pour client
bash ./scripts/generate_architecture_doc.sh
```

**Contient:**
- Résumé exécutif
- Défi métier
- Bénéfices business
- Sécurité & conformité
- Coût/ROI
- Roadmap

**Génère:** `ARCHITECTURE_TECHNIQUE_CLIENT.md`

---

## 🌐 Exécution Pipeline GitLab CI

### Configuration Runner Local (optionnel)

```bash
# Démarrer GitLab Runner en Docker
gitlab-runner register \
  --url http://localhost:3080 \
  --registration-token <token> \
  --executor docker \
  --docker-image alpine:latest

# Ou via Docker Compose (déjà inclus)
docker-compose up -d runner
```

### Déclencher Pipeline

```bash
# Via commit/push
git add .
git commit -m "Feature: Add new batch processor"
git push origin main

# Pipeline exécutée auto sur events:
# - merge_requests
# - push to main/develop
```

### Consulter Logs Pipeline

```bash
# Via GitLab UI
gitlab > Projects > CI/CD > Pipelines

# Via CLI
gitlab pipeline list --project spring-batch-devsecops
gitlab pipeline show <pipeline_id> --trace
```

### Conditions d'Arrêt Pipeline

❌ **Pipeline échoue si:**
- ❌ Tests échouent
- ❌ SonarQube Quality Gate échoue
- ❌ CVE CRITICAL/HIGH détecté (Trivy)
- ❌ Secret détecté (Gitleaks)
- ❌ CVSS >= 7 (OWASP Dependency Check)

✅ **Continue malgré:**
- ⚠️ Semgrep finding (log seulement)
- ⚠️ Code review IA (for reference)

---

## 🔐 Code Review IA (Claude)

### Configuration

```bash
# Exporter votre clé API Anthropic
export CLAUDE_API_KEY="sk-ant-..."

# Ou créer .env (non commité)
echo 'CLAUDE_API_KEY=sk-ant-...' > .env.local
source .env.local
```

### Exécution Manuel

```bash
bash ./scripts/claude_review.sh
```

**Outputs:**
- `REVIEW_REPORT.md` - Rapport markdown
- Format professionnel tech lead senior
- Critique constructive

### Contenu Review

```markdown
## 📋 Résumé Exécutif
- Fichiers modifiés
- Niveau risque: 🔴 CRITIQUE / 🟠 MAJEUR / 🟡 MINEUR

## 🔐 Sécurité
- Vulnérabilités détectées
- Risques injection/XSS/CSRF

## ⚡ Performance
- Points inefficacité
- Requêtes N+1
- Allocation mémoire

## 🏗️ Architecture
- Respect patterns
- Couples/Dépendances

## 🧪 Testing
- Coverage estimé
- Tests manquants critiques

## ✅ Recommandations TOP 3
1. [Priorité 1]
2. [Priorité 2]
3. [Priorité 3]
```

---

## 📚 Génération Documentation Architecture

### Exécution

```bash
bash ./scripts/generate_architecture_doc.sh
```

**Génère:** `ARCHITECTURE_TECHNIQUE_CLIENT.md`

### Contenu Document

- ✅ Résumé exécutif
- ✅ Défi métier + ROI
- ✅ Architecture simplifiée (diagramme ASCII)
- ✅ Bénéfices métier concrets
- ✅ Sécurité & conformité
- ✅ Performance & robustesse
- ✅ Scalabilité future
- ✅ Coût total propriété
- ✅ Roadmap
- ✅ FAQ

**Cible:** Décideurs non-techniques (C-level, PMO)

---

## 📊 Monitoring & Observabilité

### Actuator Endpoints

```bash
# Health check
curl http://localhost:8080/actuator/health

# Metrics
curl http://localhost:8080/actuator/metrics

# Logs des applications
curl http://localhost:8080/actuator/loggers

# Info application
curl http://localhost:8080/actuator/info

# Prometheus format
curl http://localhost:8080/actuator/prometheus
```

### Logs

```bash
# Voir tous les logs
docker-compose logs

# Follow logs (tail -f)
docker-compose logs -f spring-batch-app

# Logs SonarQube
docker-compose logs -f sonarqube

# Logs sur disque
tail -f logs/*.log
```

### SonarQube Dashboard

Acceder: http://localhost:9000

**Métriques observées:**
- Lines of Code
- Code Smells
- Duplications
- Coverage
- Security Rating
- Reliability Rating

---

## 🧪 Tests

### Exécuter les Tests

```bash
# Tests unitaires
mvn test

# Tests d'intégration
mvn verify

# Test spécifique
mvn test -Dtest=ProductTest

# Avec coverage rapport
mvn test jacoco:report
# Report: target/site/jacoco/index.html
```

### Structure Tests

```
src/test/
├── java/com/batch/
│   ├── ProductBatchIntegrationTest    # Spring Boot integration
│   ├── entity/ProductTest             # Entity unit tests
│   └── processor/ProductItemProcessorTest  # Processor logic
└── resources/
    └── test-products.csv              # Test data
```

### Jobs Test

```java
@SpringBatchTest
@SpringBootTest
@ActiveProfiles("test")
public class ProductBatchIntegrationTest {
    @Autowired private JobLauncherTestUtils jobLauncherTestUtils;
    
    // JobExecution = jobLauncherTestUtils.launchJob()
    // assertions sur: BatchStatus, read count, write count
}
```

---

## 🐳 Docker

### Build Image

```bash
# Production (multi-stage)
docker build -f docker/Dockerfile \
             -t spring-batch-devsecops:1.0.0 .

# Dev simplifié
docker build -f docker/Dockerfile.simple \
             -t spring-batch-devsecops:dev .
```

### Run Container

```bash
# Avec variables d'env
docker run -p 8080:8080 \
           -e SPRING_PROFILES_ACTIVE=prod \
           spring-batch-devsecops:latest

# Avec volume data
docker run -p 8080:8080 \
           -v $(pwd)/data:/data \
           spring-batch-devsecops:latest
```

### Docker Compose

```bash
# Démarrer
docker-compose up -d

# Arrêter
docker-compose down

# Arrêter + supprimer volumes
docker-compose down -v

# Logs
docker-compose logs -f

# Exécution dans container
docker-compose exec spring-batch-app sh
```

---

## 🔧 Configuration

### application.yml - Variables Importantes

```yaml
batch:
  file:
    input: file:/data/products.csv    # Chemin CSV
  chunk:
    size: 100                          # Items par chunk
  retry:
    limit: 3                           # Retries par item
  skip:
    limit: 10                          # Skip max
```

### Profils Spring

```bash
# Dev (dev + logs détaillés)
SPRING_PROFILES_ACTIVE=dev mvn spring-boot:run

# Test (config test)
mvn test -Dspring.profiles.active=test

# Prod (performance optimisée)
docker-compose --env-file .env.prod up
```

---

## 🚨 Troubleshooting

### Port déjà utilisé

```bash
# Libérer le port
lsof -i :8080 | grep LISTEN | awk '{print $2}' | xargs kill -9
```

### SonarQube ne démarre pas

```bash
# Vérifier les logs
docker-compose logs sonarqube

# Attendre plus longtemps (jusqu'à 2 min au démarrage initial)
docker-compose logs -f sonarqube | grep "SonarQube is up"
```

### Tests échouent en CI/CD

```bash
# Exécuter en local avec même env
mvn clean test -Dspring.profiles.active=test

# Voir les logs détaillés
mvn test -X 2>&1 | tail -500
```

### Erreur "No such file or directory: /data/products.csv"

```bash
# Créer le répertoire et fichier CSV
mkdir -p data
cat > data/products.csv << 'EOF'
code,name,description,price,quantity
PROD-001,Product 1,Desc,99.99,10
EOF
```

---

## 📈 Scalabilité Future

### 🌐 Migration OVH Cloud

✅ **Actuellement:** Docker Compose local  
✅ **Prêt pour:** Kubernetes, Docker Swarm, AppService Azure... etc

**Fichiers migration:**
- `docker-compose.yml` → Kubernetes manifests
- `config/` → ConfigMaps/Secrets
- `docker/Dockerfile` → OCI compliant (ready ASP, AKS, OVH)

### 📊 Augmenter Volume

```yaml
# Adapter chunk size
batch:
  chunk:
    size: 5000  # Augmenter de 100 à 5000

# Optimiser DB
spring:
  datasource:
    hikari:
      maximum-pool-size: 20  # Connection pool

# JVM tunning
JAVA_OPTS: "-XX:+UseG1GC -XX:MaxGCPauseMillis=200 -Xmx4g"
```

### 📍 Multi-Nodes

```yaml
# Docker Swarm
docker swarm init
docker stack deploy -c docker-compose.yml batch

# Kubernetes
kubectl apply -f k8s/
kubectl scale deployment spring-batch --replicas=3
```

---

## 🤝 Contribution

### Git Workflow

```bash
# 1. Fork + clone
git clone https://github.com/YOUR-FORK/spring-batch-devsecops
cd spring-batch-devsecops

# 2. Feature branch
git checkout -b feature/my-feature

# 3. Commit + push
git add .
git commit -m "Feature: Add XYZ"
git push origin feature/my-feature

# 4. Ouvrir PR
# Pipeline CI/CD exécutée automatiquement
# Pipeline doit passer: build, tests, quality gate, security

# 5. Merge après approval
```

### Before Commit

```bash
# Lancer la qualité locale
mvn clean package   # Compile + tests + quality gates

# Commit seulement si ✅ PASSED
```

---

## 📚 Documentation Supplémentaire

- [Spring Batch Official Docs](https://spring.io/projects/spring-batch)
- [Spring Boot 3 Documentation](https://spring.io/projects/spring-boot)
- [SonarQube Setup Guide](https://docs.sonarqube.org/latest/)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)

---

## 📞 Support

- 📧 Email: architecture@company.com
- 💬 Slack: #batch-platform
- 🐛 Issues: GitHub Issues
- 📝 Wiki: (à créer)

---

## 📄 Licence

Ce projet est fourni à titre d'exemple éducatif.

---

## ✅ Checklist Initial

Pour démarrer rapidement:

- [ ] Clone du repo
- [ ] Java 17+ & Maven & Docker installés
- [ ] `bash ./scripts/start-local.sh`
- [ ] Accéder http://localhost:8080
- [ ] Accéder http://localhost:9000 (SonarQube)
- [ ] Lancer batch: `bash ./scripts/run-batch-job.sh`
- [ ] Review résultats: SonarQube dashboard
- [ ] Explorer CI/CD via `.gitlab-ci.yml`

---

**Enjoy Spring Batch DevSecOps! 🚀**

*Document mis à jour: $(date)*

