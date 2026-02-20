#!/bin/bash
# Initialize Git Repository for Spring Batch DevSecOps Project

echo "🔧 Initialisation du Repository Git"
echo "===================================="
echo ""

# Check if already initialized
if [ -d .git ]; then
    echo "⚠️  Git repository already initialized"
    git status
    exit 0
fi

# Initialize
git init
echo "✅ Git repository initialized"
echo ""

# Add remote (customize as needed)
echo "📍 Configurer le remote (optional):"
echo "   git remote add origin https://github.com/your-org/spring-batch-devsecops.git"
echo ""

# Initial commit
echo "📝 Premier commit..."
git add -A
git commit -m "Initial commit: Spring Batch DevSecOps project

- Complete Spring Boot 3 + Spring Batch application
- Full DevSecOps pipeline (Sonar, Semgrep, OWASP, Trivy, Gitleaks)
- Docker & Docker Compose support
- GitLab CI/CD integration (100+ lines)
- AI-powered code review (Claude API)
- Automated architecture documentation
- Complete test suite (JUnit 5 + Spring Batch TestUtils)
- Production-ready configuration"

echo ""
echo "✅ Initial commit créé"
echo ""

# Show status
echo "📊 Git Status:"
git log --oneline -1
echo ""
git status
