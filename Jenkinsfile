// =============================================================================
// Jenkinsfile - Spring Batch DevSecOps Pipeline
// Migration depuis GitLab CI vers Jenkins
// Architecture: 100% locale, production-grade
// Compatible: OVH Cloud, Secteur Public (GIP MDS)
// =============================================================================

pipeline {
    agent any

    tools {
        maven 'Maven-3.9'
        jdk 'JDK-17'
    }

    environment {
        // Application
        IMAGE_NAME        = 'spring-batch-devsecops'
        IMAGE_TAG         = "${env.BUILD_NUMBER}-${env.GIT_COMMIT?.take(8) ?: 'latest'}"
        REGISTRY          = 'localhost/batch'

        // SonarQube
        SONAR_HOST_URL    = 'http://sonarqube:9000'
        SONAR_PROJECT_KEY = 'spring-batch-devsecops'
        SONAR_LOGIN       = credentials('sonarqube-token')

        // Elasticsearch
        ELASTICSEARCH_URL = 'http://elasticsearch:9200'

        // Claude AI
        CLAUDE_API_KEY    = credentials('claude-api-key')

        // Maven
        MAVEN_OPTS        = '-Xmx1024m -XX:+UseG1GC'
    }

    options {
        timestamps()
        ansiColor('xterm')
        buildDiscarder(logRotator(numToKeepStr: '20'))
        disableConcurrentBuilds()
        timeout(time: 60, unit: 'MINUTES')
    }

    stages {

        // =====================================================================
        // STAGE 1: CHECKOUT
        // =====================================================================
        stage('Checkout') {
            steps {
                echo '=== CHECKOUT SOURCE CODE ==='
                checkout scm
                sh 'git log --oneline -5'
                sh 'echo "Branch: ${GIT_BRANCH}"'
                sh 'echo "Commit: ${GIT_COMMIT}"'
            }
        }

        // =====================================================================
        // STAGE 2: BUILD MAVEN
        // =====================================================================
        stage('Build Maven') {
            steps {
                echo '=== BUILD MAVEN ==='
                sh 'mvn clean package -DskipTests -q'
                sh 'ls -la target/*.jar'
            }
            post {
                success {
                    archiveArtifacts artifacts: 'target/*.jar', fingerprint: true
                }
            }
        }

        // =====================================================================
        // STAGE 3: TESTS UNITAIRES
        // =====================================================================
        stage('Tests Unitaires') {
            steps {
                echo '=== TESTS UNITAIRES ==='
                sh 'mvn test -q'
                sh 'mvn jacoco:report -q'
            }
            post {
                always {
                    junit testResults: 'target/surefire-reports/**/*.xml', allowEmptyResults: true
                    jacoco(
                        execPattern: 'target/jacoco.exec',
                        classPattern: 'target/classes',
                        sourcePattern: 'src/main/java',
                        exclusionPattern: '**/config/**,**/entity/**'
                    )
                }
            }
        }

        // =====================================================================
        // STAGE 4: TESTS INTEGRATION
        // =====================================================================
        stage('Tests Integration') {
            steps {
                echo '=== TESTS INTEGRATION ==='
                sh 'mvn verify -q'
            }
            post {
                always {
                    junit testResults: 'target/failsafe-reports/**/*.xml', allowEmptyResults: true
                }
            }
        }

        // =====================================================================
        // STAGE 5: SONARQUBE ANALYSIS
        // =====================================================================
        stage('SonarQube Analysis') {
            steps {
                echo '=== SONARQUBE ANALYSIS ==='
                script {
                    // Attendre que SonarQube soit pret
                    def sonarReady = false
                    for (int i = 0; i < 30; i++) {
                        try {
                            def response = sh(
                                script: "curl -s -u admin:admin ${SONAR_HOST_URL}/api/system/health",
                                returnStdout: true
                            ).trim()
                            if (response.contains('GREEN')) {
                                sonarReady = true
                                echo 'SonarQube est pret'
                                break
                            }
                        } catch (Exception e) {
                            echo "Attente SonarQube... (${i+1}/30)"
                        }
                        sleep(time: 2, unit: 'SECONDS')
                    }
                    if (!sonarReady) {
                        error 'SonarQube non disponible apres 60 secondes'
                    }
                }

                withSonarQubeEnv('SonarQube-Local') {
                    sh """
                        mvn sonar:sonar \
                            -Dsonar.projectKey=${SONAR_PROJECT_KEY} \
                            -Dsonar.projectName="Spring Batch DevSecOps" \
                            -Dsonar.host.url=${SONAR_HOST_URL} \
                            -Dsonar.sources=src/main/java \
                            -Dsonar.tests=src/test/java \
                            -Dsonar.java.binaries=target/classes \
                            -Dsonar.coverage.jacoco.xmlReportPaths=target/site/jacoco/jacoco.xml \
                            -q
                    """
                }
            }
        }

        // =====================================================================
        // STAGE 6: QUALITY GATE
        // =====================================================================
        stage('Quality Gate') {
            steps {
                echo '=== QUALITY GATE VALIDATION ==='
                timeout(time: 5, unit: 'MINUTES') {
                    script {
                        // Attendre le resultat du Quality Gate
                        sleep(time: 10, unit: 'SECONDS')
                        def qgStatus = sh(
                            script: """
                                curl -s -u admin:admin \
                                    "${SONAR_HOST_URL}/api/qualitygates/project_status?projectKey=${SONAR_PROJECT_KEY}" \
                                    | jq -r '.projectStatus.status'
                            """,
                            returnStdout: true
                        ).trim()

                        echo "Quality Gate Status: ${qgStatus}"

                        if (qgStatus != 'OK' && qgStatus != 'NONE') {
                            // Indexer l'echec dans Elasticsearch
                            indexToElasticsearch('quality-gate', [
                                status: 'FAILED',
                                project: SONAR_PROJECT_KEY,
                                build: env.BUILD_NUMBER
                            ])
                            error "Quality Gate ECHOUE! Status: ${qgStatus}"
                        }
                        echo 'Quality Gate REUSSI!'
                    }
                }
            }
        }

        // =====================================================================
        // STAGE 7: SEMGREP SAST
        // =====================================================================
        stage('Semgrep SAST') {
            steps {
                echo '=== SEMGREP SAST SCAN ==='
                sh '''
                    semgrep --config=p/java src/ --json -o semgrep-results.json 2>/dev/null || true
                    semgrep --config=p/security-audit src/ --json -o semgrep-security.json 2>/dev/null || true
                    semgrep --config=p/owasp-top-ten src/ --json -o semgrep-owasp.json 2>/dev/null || true

                    echo "=== Resultats Semgrep ==="
                    if [ -f semgrep-results.json ]; then
                        FINDINGS=$(cat semgrep-results.json | jq '.results | length' 2>/dev/null || echo "0")
                        echo "Findings Java: $FINDINGS"
                    fi
                    if [ -f semgrep-security.json ]; then
                        SECURITY=$(cat semgrep-security.json | jq '.results | length' 2>/dev/null || echo "0")
                        echo "Security findings: $SECURITY"
                    fi
                    if [ -f semgrep-owasp.json ]; then
                        OWASP=$(cat semgrep-owasp.json | jq '.results | length' 2>/dev/null || echo "0")
                        echo "OWASP findings: $OWASP"
                    fi
                '''
            }
            post {
                always {
                    archiveArtifacts artifacts: 'semgrep-*.json', allowEmptyArchive: true
                }
            }
        }

        // =====================================================================
        // STAGE 8: OWASP DEPENDENCY CHECK
        // =====================================================================
        stage('OWASP Dependency Check') {
            steps {
                echo '=== OWASP DEPENDENCY CHECK ==='
                sh '''
                    mvn org.owasp:dependency-check-maven:check \
                        -DfailBuildOnCVSS=7 \
                        -DsuppressionFile=config/owasp/suppressions.xml \
                        -q 2>&1 || true

                    mkdir -p reports
                    cp target/dependency-check-report/*.json reports/ 2>/dev/null || true

                    echo "=== Resultats OWASP ==="
                    if [ -f reports/dependency-check-report.json ]; then
                        HIGH=$(cat reports/dependency-check-report.json | jq '[.dependencies[]?.vulnerabilities[]? | select(.severity == "HIGH")] | length' 2>/dev/null || echo "0")
                        CRITICAL=$(cat reports/dependency-check-report.json | jq '[.dependencies[]?.vulnerabilities[]? | select(.severity == "CRITICAL")] | length' 2>/dev/null || echo "0")
                        echo "HIGH: $HIGH | CRITICAL: $CRITICAL"

                        if [ "$CRITICAL" -gt 0 ] 2>/dev/null; then
                            echo "ATTENTION: Vulnerabilites CRITICAL detectees!"
                        fi
                    fi
                '''
            }
            post {
                always {
                    archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
                    archiveArtifacts artifacts: 'target/dependency-check-report/**', allowEmptyArchive: true
                }
            }
        }

        // =====================================================================
        // STAGE 9: GITLEAKS (Detection de secrets)
        // =====================================================================
        stage('Gitleaks Scan') {
            steps {
                echo '=== GITLEAKS SECRET SCAN ==='
                script {
                    def exitCode = sh(
                        script: '''
                            gitleaks detect --source . \
                                --report-format json \
                                --report-path gitleaks-report.json \
                                2>&1 || true
                        ''',
                        returnStatus: true
                    )

                    if (fileExists('gitleaks-report.json')) {
                        def leaksCount = sh(
                            script: "cat gitleaks-report.json | jq '. | length' 2>/dev/null || echo '0'",
                            returnStdout: true
                        ).trim()

                        echo "Secrets detectes: ${leaksCount}"

                        if (leaksCount.toInteger() > 0) {
                            // Indexer l'alerte dans Elasticsearch
                            indexToElasticsearch('security-alerts', [
                                type: 'secret-leak',
                                count: leaksCount,
                                build: env.BUILD_NUMBER
                            ])
                            error "SECRETS DETECTES! ${leaksCount} secret(s) trouve(s). Pipeline bloquee."
                        }
                    }
                    echo 'Aucun secret detecte.'
                }
            }
            post {
                always {
                    archiveArtifacts artifacts: 'gitleaks-report.json', allowEmptyArchive: true
                }
            }
        }

        // =====================================================================
        // STAGE 10: DOCKER BUILD
        // =====================================================================
        stage('Docker Build') {
            steps {
                echo '=== DOCKER BUILD ==='
                sh """
                    docker build -f docker/Dockerfile \
                        -t ${IMAGE_NAME}:${IMAGE_TAG} \
                        -t ${IMAGE_NAME}:latest \
                        --label "build.number=${env.BUILD_NUMBER}" \
                        --label "build.commit=${env.GIT_COMMIT}" \
                        .
                    docker images | grep ${IMAGE_NAME}
                """
            }
        }

        // =====================================================================
        // STAGE 11: TRIVY SCAN
        // =====================================================================
        stage('Trivy Scan') {
            steps {
                echo '=== TRIVY VULNERABILITY SCAN ==='
                script {
                    sh """
                        trivy image --severity HIGH,CRITICAL \
                            --format json \
                            --output trivy-report.json \
                            ${IMAGE_NAME}:${IMAGE_TAG} 2>&1 || true

                        trivy image --severity HIGH,CRITICAL \
                            ${IMAGE_NAME}:${IMAGE_TAG} > trivy-report.txt 2>&1 || true

                        echo "=== Resultats Trivy ==="
                        cat trivy-report.txt || true
                    """

                    if (fileExists('trivy-report.json')) {
                        def highVulns = sh(
                            script: """
                                cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "HIGH")] | length' 2>/dev/null || echo '0'
                            """,
                            returnStdout: true
                        ).trim()

                        def criticalVulns = sh(
                            script: """
                                cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity == "CRITICAL")] | length' 2>/dev/null || echo '0'
                            """,
                            returnStdout: true
                        ).trim()

                        echo "Trivy - HIGH: ${highVulns} | CRITICAL: ${criticalVulns}"

                        if (criticalVulns.toInteger() > 0) {
                            indexToElasticsearch('security-alerts', [
                                type: 'trivy-critical',
                                high: highVulns,
                                critical: criticalVulns,
                                image: "${IMAGE_NAME}:${IMAGE_TAG}",
                                build: env.BUILD_NUMBER
                            ])
                            unstable "Vulnerabilites CRITICAL Trivy detectees!"
                        }
                    }
                }
            }
            post {
                always {
                    archiveArtifacts artifacts: 'trivy-report.*', allowEmptyArchive: true
                }
            }
        }

        // =====================================================================
        // STAGE 12: CLAUDE AI CODE REVIEW
        // =====================================================================
        stage('Claude AI Review') {
            when {
                expression { return env.CLAUDE_API_KEY && env.CLAUDE_API_KEY != '' }
            }
            steps {
                echo '=== CLAUDE AI CODE REVIEW ==='
                sh '''
                    if [ -f scripts/claude_review.sh ]; then
                        chmod +x scripts/claude_review.sh
                        bash scripts/claude_review.sh || true
                    else
                        echo "Script claude_review.sh non trouve"
                    fi
                '''
            }
            post {
                always {
                    archiveArtifacts artifacts: 'REVIEW_REPORT.md', allowEmptyArchive: true
                }
            }
        }

        // =====================================================================
        // STAGE 13: CLAUDE ARCHITECTURE DOC
        // =====================================================================
        stage('Generate Architecture Doc') {
            when {
                allOf {
                    branch 'main'
                    expression { return env.CLAUDE_API_KEY && env.CLAUDE_API_KEY != '' }
                }
            }
            steps {
                echo '=== GENERATION DOCUMENTATION ARCHITECTURE ==='
                sh '''
                    if [ -f scripts/generate_architecture_doc.sh ]; then
                        chmod +x scripts/generate_architecture_doc.sh
                        bash scripts/generate_architecture_doc.sh || true
                    else
                        echo "Script generate_architecture_doc.sh non trouve"
                    fi
                '''
            }
            post {
                always {
                    archiveArtifacts artifacts: 'ARCHITECTURE_TECHNIQUE_CLIENT.md', allowEmptyArchive: true
                    archiveArtifacts artifacts: 'docs/**', allowEmptyArchive: true
                }
            }
        }

        // =====================================================================
        // STAGE 14: INDEX RESULTS TO ELASTICSEARCH
        // =====================================================================
        stage('Index Results') {
            steps {
                echo '=== INDEXATION ELASTICSEARCH ==='
                sh '''
                    chmod +x scripts/jenkins-es-index.sh 2>/dev/null || true
                    if [ -f scripts/jenkins-es-index.sh ]; then
                        bash scripts/jenkins-es-index.sh
                    else
                        echo "Script jenkins-es-index.sh non trouve, indexation ignoree"
                    fi
                '''
            }
        }
    }

    // =========================================================================
    // POST ACTIONS
    // =========================================================================
    post {
        always {
            echo '=== PIPELINE TERMINEE ==='
            script {
                // Indexer le resultat final dans Elasticsearch
                def pipelineResult = [
                    job_name   : env.JOB_NAME,
                    build_number: env.BUILD_NUMBER,
                    status     : currentBuild.currentResult,
                    duration_ms: currentBuild.duration,
                    timestamp  : new Date().format("yyyy-MM-dd'T'HH:mm:ss.SSSZ"),
                    branch     : env.GIT_BRANCH ?: 'unknown',
                    commit     : env.GIT_COMMIT ?: 'unknown'
                ]
                indexToElasticsearch('jenkins-builds', pipelineResult)
            }
        }
        success {
            echo 'Pipeline REUSSIE!'
        }
        failure {
            echo 'Pipeline ECHOUEE!'
        }
        unstable {
            echo 'Pipeline INSTABLE - Verifier les rapports de securite'
        }
        cleanup {
            cleanWs()
        }
    }
}

// =============================================================================
// FONCTIONS UTILITAIRES
// =============================================================================

/**
 * Indexer un document dans Elasticsearch
 */
def indexToElasticsearch(String index, Map data) {
    try {
        data.put('@timestamp', new Date().format("yyyy-MM-dd'T'HH:mm:ss.SSSZ"))
        data.put('pipeline', 'spring-batch-devsecops')
        data.put('environment', 'local')

        def jsonData = groovy.json.JsonOutput.toJson(data)

        sh """
            curl -s -X POST "${ELASTICSEARCH_URL}/${index}-\$(date +%Y.%m.%d)/_doc" \
                -H 'Content-Type: application/json' \
                -d '${jsonData}' || true
        """
    } catch (Exception e) {
        echo "Avertissement: Impossible d'indexer dans Elasticsearch: ${e.message}"
    }
}
