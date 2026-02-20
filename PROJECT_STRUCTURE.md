# Spring Batch DevSecOps - Structure du Projet

```
spring-batch-devsecops/
│
├── 📁 src/
│   ├── 📂 main/
│   │   ├── java/com/batch/
│   │   │   ├── Application.java                      # Spring Boot entry point
│   │   │   │
│   │   │   ├── 📂 config/
│   │   │   │   ├── BatchConfiguration.java           # Global batch config
│   │   │   │   └── ProductBatchConfiguration.java    # Job + Step definition
│   │   │   │
│   │   │   ├── 📂 entity/
│   │   │   │   └── Product.java                      # JPA Entity
│   │   │   │
│   │   │   ├── 📂 repository/
│   │   │   │   └── ProductRepository.java            # Spring Data JPA
│   │   │   │
│   │   │   ├── 📂 processor/
│   │   │   │   └── ProductItemProcessor.java         # Transform logic
│   │   │   │
│   │   │   └── 📂 listener/
│   │   │       ├── ProductJobListener.java           # Job events (before/after)
│   │   │       └── ProductSkipListener.java          # Skip handling
│   │   │
│   │   └── resources/
│   │       ├── application.yml                       # Main configuration
│   │       ├── application-test.yml                  # Test profile
│   │       │
│   │       ├── 📂 db/
│   │       │   ├── schema.sql                        # DDL (Batch tables + Product)
│   │       │   └── data.sql                          # Initial data
│   │       │
│   │       └── 📂 data/
│   │           └── products.csv                      # CSV input sample
│   │
│   └── 📂 test/
│       ├── java/com/batch/
│       │   ├── ProductBatchIntegrationTest.java      # Integration tests (Spring Batch TestUtils)
│       │   │
│       │   ├── entity/
│       │   │   └── ProductTest.java                  # Entity unit tests
│       │   │
│       │   └── processor/
│       │       └── ProductItemProcessorTest.java     # Processor logic tests
│       │
│       └── resources/
│           └── test-products.csv                     # Test data for IT
│
├── 📁 docker/
│   ├── Dockerfile                                    # Multi-stage production build
│   ├── Dockerfile.simple                             # Simplified dev build
│   └── .dockerignore                                 # Docker build context filter
│
├── 📁 config/                                         # DevSecOps Configurations
│   ├── 📂 sonar/
│   │   └── sonar-project.properties                  # SonarQube configuration
│   │
│   ├── 📂 semgrep/
│   │   ├── semgrep.yml                               # Semgrep SAST rules
│   │   └── setup.sh                                  # Semgrep initialization
│   │
│   ├── 📂 owasp/
│   │   └── suppressions.xml                          # CVE suppressions
│   │
│   ├── 📂 trivy/
│   │   └── scan.sh                                   # Trivy image scanning
│   │
│   └── 📂 checkstyle/
│       └── checkstyle.xml                            # Code style rules
│
├── 📁 scripts/                                        # Automation Scripts
│   ├── start-local.sh                                # Full local environment startup
│   ├── run-batch-job.sh                              # Manual job execution
│   ├── claude_review.sh                              # IA code review (Claude)
│   └── generate_architecture_doc.sh                  # Auto documentation generation
│
├── 📁 docs/                                           # Documentation
│   └── (generated files)
│
├── 📁 logs/                                           # Runtime logs
│   └── (generated files)
│
├── 📁 data/                                           # Input/Output data
│   ├── products.csv                                  # CSV input
│   └── (other data files)
│
├── pom.xml                                            # Maven POM - Dependencies & Plugins
├── docker-compose.yml                                # Docker Compose Stack
├── .gitlab-ci.yml                                    # GitLab CI/CD Pipeline
├── .gitignore                                        # Git ignore rules
├── README.md                                         # This project guide (comprehensive)
├── PROJECT_STRUCTURE.md                              # This file
└── LICENSE                                           # License

```

## 📊 Dependency Flow

```
┌─────────────────────────────────────────────────────┐
│         Docker Compose Stack (Local)                │
├─────────────────────────────────────────────────────┤
│                                                     │
│  ┌──────────────────┐      ┌──────────────────┐   │
│  │ spring-batch-app │◄────►│ sonarqube:9000   │   │
│  │ (Java 17)        │      │ (Dashboard)      │   │
│  │ Port: 8080       │      │                  │   │
│  └──────────────────┘      └──────────────────┘   │
│          │                           │              │
│          ├──────────────────────────┼──────┐       │
│          │                          │      │       │
│          v                          v      v       │
│   ┌──────────────────┐      ┌──────────────────┐  │
│   │     H2 DB        │      │ Postgres (Sonar) │  │
│   │  (in-memory)     │      │   Port: 5432     │  │
│   └──────────────────┘      └──────────────────┘  │
│                                                     │
│  ┌──────────────────────────────────────────────┐ │
│  │     Volumes (Data Persistence)               │ │
│  ├──────────────────────────────────────────────┤ │
│  │ • ./data/ → /data (CSV input)                │ │
│  │ • ./logs/ → /app/logs (Application logs)     │ │
│  │ • sonarqube-data → /opt/sonarqube/data       │ │
│  │ • postgres-data → /var/lib/postgresql/data   │ │
│  └──────────────────────────────────────────────┘ │
│                                                     │
└─────────────────────────────────────────────────────┘
```

## 🔄 Data Flow (Batch Processing)

```
┌──────────────────────┐
│  products.csv        │
│  (input file)        │
└──────────┬───────────┘
           │
           v
┌──────────────────────────────────────────┐
│  FlatFileItemReader (CSV Parser)         │
│  • Délimiteur: , (comma)                 │
│  • Skip header: 1 ligne                  │
│  • BeanWrapperFieldSetMapper             │
└──────────┬───────────────────────────────┘
           │
           v (chunk = 100 items)
┌──────────────────────────────────────────┐
│  ProductItemProcessor (Transformer)      │
│  • Validation (price, quantity)          │
│  • Normalisation (uppercase code)        │
│  • Génération batchId (UUID)             │
│  • Gestion d'erreurs                     │
└──────────┬───────────────────────────────┘
           │
           v
┌──────────────────────────────────────────┐
│  ErrorHandler                            │
│  • Retry policy (max 3)                  │
│  • Skip policy (max 10)                  │
│  • Logging d'erreurs                     │
└──────────┬───────────────────────────────┘
           │
           v
┌──────────────────────────────────────────┐
│  JpaItemWriter (Persistence)             │
│  • Batch write to products table          │
│  • Transaction management                │
│  • Audit (created_at, updated_at)        │
└──────────┬───────────────────────────────┘
           │
           v
┌──────────────────────────────────────────┐
│  H2 Database                             │
│  products { id, code, name, price,       │
│            quantity, created_at, ... }   │
└──────────────────────────────────────────┘
           │
           v
┌──────────────────────────────────────────┐
│  JobExecutionListener                    │
│  • Logging exécution                     │
│  • Statistics (read, write, skip count)  │
│  • Status reporting                      │
└──────────────────────────────────────────┘
```

## 🔐 Security Scanning Flow (CI/CD)

```
┌───────────────────────────────────┐
│       Code Commit (git push)       │
└────────────┬──────────────────────┘
             │
             v
┌───────────────────────────────────┐
│    GitLab CI/CD Pipeline Trigger   │
└────────────┬──────────────────────┘
             │
      ┌──────┴──────┬────────┬────────┬────────┐
      │             │        │        │        │
      v             v        v        v        v
  ┌─────────┐   ┌──────┐ ┌──────┐ ┌────────┐ ┌────────┐
  │  BUILD  │   │ TEST │ │ SONAR│ │SEMGREP │ │ OWASP  │
  │         │   │      │ │      │ │        │ │  DEP   │
  └────┬────┘   └──┬───┘ └──┬───┘ └────┬───┘ └───┬────┘
       │           │        │          │         │
       └───────────┴────────┴──────────┴────┬────┘
                                            │
                    ┌───────────────────────┤
                    │ All checks passed ✅  │
                    │ or                    │
                    │ continue on warnings  │
                    │                       │
                    v                       v
              ┌──────────┐         ┌──────────────┐
              │  DOCKER  │         │ GITLEAKS SEC │
              │  BUILD   │         │ SCAN         │
              └────┬─────┘         └────┬─────────┘
                   │                    │
                   v                    v
              ┌──────────┐         ┌──────────┐
              │  TRIVY   │         │ AI REVIEW│
              │  SCAN    │         │ (Claude) │
              └────┬─────┘         └────┬─────┘
                   │                    │
                   └────────┬───────────┘
                            │
                            v
                    ┌──────────────────┐
                    │ ARCH DOC GENERATE│
                    │ (Claude)         │
                    └────────┬─────────┘
                             │
                             v
                     ┌────────────────┐
                     │ ARTIFACTS      │
                     │ Report upload  │
                     └────────────────┘
```

## 📊 Quality Gates & Failure Conditions

```
┌─────────────────────────────────────────────────────────────┐
│               QUALITY GATE CHECKS                           │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ✅ BUILD              Compilation successful              │
│  ✅ UNIT TESTS         All tests passing (JUnit)           │
│  ✅ INTEGRATION TESTS  All Spring Batch IT passing         │
│  ✅ SONARQUBE          Quality gate OK (coverage > 80%)    │
│  ✅ SEMGREP            No critical SAST issues             │
│  ✅ OWASP DEP-CHECK    No CVE with CVSS >= 7              │
│  ✅ GITLEAKS           No secrets committed                │
│  ⚠️  TRIVY              Log findings (no failure)           │
│  ⚠️  AI REVIEW          For reference (no failure)         │
│                                                             │
│  ❌ PIPELINE FAILS IF:                                      │
│  • SonarQube Quality Gate FAILED                           │
│  • CVE CRITICAL/HIGH detected (Trivy)                      │
│  • Secrets detected (Gitleaks) - HARD FAIL                 │
│  • CVSS >= 7 (OWASP Dependency Check)                      │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## 💾 File Purposes

| File | Purpose | Maintained By |
|------|---------|---------------|
| `pom.xml` | Maven dependencies & build | Dev Team |
| `src/main/...` | Application source code | Dev Team |
| `src/test/...` | Unit & integration tests | Dev Team |
| `docker/Dockerfile*` | Container images | DevOps/Dev |
| `docker-compose.yml` | Local orchestration | DevOps |
| `.gitlab-ci.yml` | CI/CD pipeline | DevOps/SecOps |
| `config/*` | Security scanning configs | SecOps |
| `scripts/*` | Automation & helper scripts | DevOps |
| `README.md` | Documentation | Dev Team |
| `.gitignore` | Git ignore patterns | Dev Team |

---

Generated: **2026-02-20**
