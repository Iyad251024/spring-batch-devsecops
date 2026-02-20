#!/bin/bash
# Quick Start Guide Script

cat << 'EOF'
╔════════════════════════════════════════════════════════════════════════════╗
║                                                                            ║
║           🚀 SPRING BATCH DEVSECOPS - QUICK START GUIDE 🚀                ║
║                                                                            ║
║              Spring Boot 3 + Spring Batch + DevSecOps Complète            ║
║                     100% Open Source - Local Execution                     ║
║                                                                            ║
╚════════════════════════════════════════════════════════════════════════════╝

📋 ÉTAPES RAPIDES:
══════════════════════════════════════════════════════════════════════════════

1️⃣  PRÉREQUIS
   ✓ Java 17+:     java -version
   ✓ Maven 3.8+:   mvn -v
   ✓ Docker:       docker --version
   ✓ Docker Compose: docker-compose --version

2️⃣  CLONE & CONFIGURATION
   $ git clone <repository>
   $ cd spring-batch-devsecops

3️⃣  DÉMARRAGE AUTOMATIQUE (RECOMMENDED)
   $ bash ./scripts/start-local.sh
   
   ✅ Compile le projet
   ✅ Lance Docker Compose
   ✅ Attend la disponibilité des services
   ✅ Affiche les URLs d'accès

4️⃣  ACCÉDER AUX SERVICES
   
   📊 Spring Batch App
      URL: http://localhost:8080
      Health: http://localhost:8080/actuator/health
   
   💾 H2 Database Console
      URL: http://localhost:8080/h2-console
      JDBC URL: jdbc:h2:mem:batchdb
      User: sa
      Password: (empty)
   
   🎯 SonarQube Dashboard
      URL: http://localhost:9000
      User: admin
      Password: admin

5️⃣  EXÉCUTER LE BATCH
   $ bash ./scripts/run-batch-job.sh
   
   Ou directement:
   $ java -jar target/spring-batch-devsecops-1.0.0.jar

6️⃣  VÉRIFIER LES RÉSULTATS
   
   Base de données:
   $ curl http://localhost:8080/h2-console
   SELECT * FROM products;
   
   SonarQube:
   $ open http://localhost:9000
   Projects → spring-batch-devsecops → Browse

7️⃣  CODE REVIEW IA (OPTIONNEL)
   
   Prérequis: CLAUDE_API_KEY
   
   $ export CLAUDE_API_KEY="sk-ant-..."
   $ bash ./scripts/claude_review.sh
   
   Génère: REVIEW_REPORT.md

8️⃣  DOCUMENTATION ARCHITECTURE (OPTIONNEL)
   
   Prérequis: CLAUDE_API_KEY
   
   $ bash ./scripts/generate_architecture_doc.sh
   
   Génère: ARCHITECTURE_TECHNIQUE_CLIENT.md

9️⃣  PIPELINE CI/CD
   
   Voir: .gitlab-ci.yml
   
   Stages:
   • build → test → sonar → semgrep → dependency-check 
   • docker-build → trivy-scan → gitleaks → ai-review → arch-doc

🔟 ARRÊTER L'ENVIRONNEMENT
   $ docker-compose down
   
   Ou supprimer aussi les volumes:
   $ docker-compose down -v


📊 STRUCTURE PROJET:
══════════════════════════════════════════════════════════════════════════════

src/
├── main/
│   ├── java/com/batch/
│   │   ├── config/         # Configuration Batch
│   │   ├── entity/         # Entités JPA
│   │   ├── repository/     # Data access
│   │   ├── processor/      # Transformation logique
│   │   └── listener/       # Event handlers
│   └── resources/
│       ├── application.yml # Config Spring
│       ├── db/schema.sql   # Schéma base
│       └── data/products.csv # CV d'entrée
│
└── test/
    ├── java/com/batch/     # Tests (JUnit 5 + Spring Batch)
    └── resources/          # Test data

config/
├── sonar/                  # SonarQube
├── semgrep/                # SAST analysis
├── owasp/                  # Dependency Check
└── trivy/                  # Container scan

scripts/
├── start-local.sh          # Démarrage complet
├── run-batch-job.sh        # Exécution job
├── claude_review.sh        # IA review
└── generate_architecture_doc.sh # Auto doc


🔐 SECURITY FEATURES:
══════════════════════════════════════════════════════════════════════════════

✅ SonarQube Community    → Code quality dashboard
✅ Semgrep               → SAST (Static Application Security Testing)
✅ OWASP Dependency Check → CVE scanning des dépendances
✅ Trivy                 → Container image scanning
✅ Gitleaks              → Secrets detection


📚 DOCUMENTATION DÉTAILLÉE:
══════════════════════════════════════════════════════════════════════════════

Voir fichiers:
• README.md              → Guide complet
• PROJECT_STRUCTURE.md   → Architecture détaillée
• .gitlab-ci.yml         → Pipeline CI/CD


🆘 TROUBLESHOOTING:
══════════════════════════════════════════════════════════════════════════════

❓ "Port 8080 already in use"
   $ lsof -i :8080 | grep LISTEN | awk '{print $2}' | xargs kill -9

❓ "SonarQube ne démarre pas"
   Attendre plus longtemps (~2 min première fois)
   $ docker-compose logs -f sonarqube | grep "SonarQube is up"

❓ "Fichier CSV non trouvé"
   $ mkdir -p data
   $ cp src/main/resources/data/products.csv data/

❓ "Java 17 not found"
   Installer Eclipse Temurin:
   https://adoptium.net/installation/


🌍 RESSOURCES:
══════════════════════════════════════════════════════════════════════════════

• Spring Batch:        https://spring.io/projects/spring-batch
• Spring Boot 3:       https://spring.io/projects/spring-boot
• SonarQube:          https://docs.sonarqube.org/latest/
• OWASP:              https://owasp.org/
• Docker:             https://docs.docker.com/
• GitLab CI:          https://docs.gitlab.com/ee/ci/


═══════════════════════════════════════════════════════════════════════════════

🎉 Ready to go? Start with:   bash ./scripts/start-local.sh

═══════════════════════════════════════════════════════════════════════════════

Generated: $(date)

EOF
