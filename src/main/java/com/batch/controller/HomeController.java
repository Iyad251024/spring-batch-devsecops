package com.batch.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * HomeController - Page d'accueil et dashboard du projet
 */
@RestController
public class HomeController {

    @GetMapping("/")
    public Map<String, Object> home() {
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("project", "Spring Batch DevSecOps");
        response.put("description", "Pipeline CI/CD locale 100% open source orientée DevSecOps");
        response.put("version", "1.0.0");
        response.put("status", "UP");
        response.put("timestamp", LocalDateTime.now().format(DateTimeFormatter.ISO_LOCAL_DATE_TIME));
        response.put("java", System.getProperty("java.version"));
        response.put("springBoot", "3.2.0");

        // Stack DevSecOps
        Map<String, String> devsecops = new LinkedHashMap<>();
        devsecops.put("codeQuality", "SonarQube - http://localhost:9000");
        devsecops.put("sast", "Semgrep");
        devsecops.put("dependencyCheck", "OWASP Dependency-Check");
        devsecops.put("containerScan", "Trivy");
        devsecops.put("secretsDetection", "Gitleaks");
        response.put("devsecopsStack", devsecops);

        // API REST
        Map<String, String> api = new LinkedHashMap<>();
        api.put("viewProducts", "GET /api/products");
        api.put("productCount", "GET /api/products/count");
        api.put("runBatchJob", "POST /api/batch/run");
        api.put("batchStatus", "GET /api/batch/status");
        response.put("api", api);

        // Liens utiles
        Map<String, String> links = new LinkedHashMap<>();
        links.put("health", "/actuator/health");
        links.put("metrics", "/actuator/metrics");
        links.put("info", "/actuator/info");
        links.put("h2Console", "/h2-console (JDBC URL: jdbc:h2:mem:batchdb)");
        links.put("sonarqube", "http://localhost:9000 (admin/admin)");
        response.put("links", links);

        // Batch info
        Map<String, String> batch = new LinkedHashMap<>();
        batch.put("jobName", "productImportJob");
        batch.put("inputFile", "/data/products.csv");
        batch.put("runCommand", "POST /api/batch/run  OU  curl -X POST http://localhost:8080/api/batch/run");
        response.put("batch", batch);

        return response;
    }
}
