package com.batch.elasticsearch;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.net.InetAddress;
import java.time.LocalDateTime;
import java.util.List;

/**
 * JobExecutionService - Service d'indexation Elasticsearch pour les executions batch
 * 
 * Responsabilites:
 * - Indexer les executions de jobs dans Elasticsearch
 * - Fournir des methodes de recherche et statistiques
 * - Generer des rapports pour Kibana
 * 
 * Compatible: Audit secteur public (GIP MDS), OVH Cloud
 */
@Service
public class JobExecutionService {

    private static final Logger logger = LoggerFactory.getLogger(JobExecutionService.class);

    private final JobExecutionElasticsearchRepository repository;

    @Value("${spring.profiles.active:local}")
    private String activeProfile;

    public JobExecutionService(JobExecutionElasticsearchRepository repository) {
        this.repository = repository;
    }

    /**
     * Indexer une execution de job dans Elasticsearch
     */
    public JobExecutionDocument indexJobExecution(JobExecutionDocument document) {
        try {
            // Enrichir le document avec metadata
            document.setEnvironment(activeProfile);
            document.setIndexedAt(LocalDateTime.now());
            
            try {
                document.setHostname(InetAddress.getLocalHost().getHostName());
            } catch (Exception e) {
                document.setHostname("unknown");
            }

            // Generer un ID unique
            if (document.getId() == null) {
                document.setId(document.getJobName() + "-" + document.getExecutionId() + "-" + System.currentTimeMillis());
            }

            JobExecutionDocument saved = repository.save(document);
            logger.info("Job execution indexee dans Elasticsearch: {}", saved);
            return saved;
        } catch (Exception e) {
            logger.warn("Impossible d'indexer dans Elasticsearch (service peut etre indisponible): {}", e.getMessage());
            return document;
        }
    }

    /**
     * Trouver les executions d'un job specifique
     */
    public List<JobExecutionDocument> findByJobName(String jobName) {
        try {
            return repository.findByJobNameOrderByStartTimeDesc(jobName);
        } catch (Exception e) {
            logger.warn("Erreur recherche Elasticsearch: {}", e.getMessage());
            return List.of();
        }
    }

    /**
     * Trouver les executions echouees
     */
    public List<JobExecutionDocument> findFailedExecutions() {
        try {
            return repository.findByStatus("FAILED");
        } catch (Exception e) {
            logger.warn("Erreur recherche Elasticsearch: {}", e.getMessage());
            return List.of();
        }
    }

    /**
     * Trouver les executions dans une plage temporelle
     */
    public List<JobExecutionDocument> findByDateRange(LocalDateTime start, LocalDateTime end) {
        try {
            return repository.findByStartTimeBetween(start, end);
        } catch (Exception e) {
            logger.warn("Erreur recherche Elasticsearch: {}", e.getMessage());
            return List.of();
        }
    }

    /**
     * Obtenir les 10 dernieres executions
     */
    public List<JobExecutionDocument> getRecentExecutions() {
        try {
            return repository.findTop10ByOrderByStartTimeDesc();
        } catch (Exception e) {
            logger.warn("Erreur recherche Elasticsearch: {}", e.getMessage());
            return List.of();
        }
    }

    /**
     * Compter les executions par statut
     */
    public long countByStatus(String status) {
        try {
            return repository.countByStatus(status);
        } catch (Exception e) {
            logger.warn("Erreur comptage Elasticsearch: {}", e.getMessage());
            return 0;
        }
    }

    /**
     * Obtenir des statistiques globales
     */
    public JobExecutionStats getStats() {
        try {
            long total = repository.count();
            long completed = repository.countByStatus("COMPLETED");
            long failed = repository.countByStatus("FAILED");
            return new JobExecutionStats(total, completed, failed);
        } catch (Exception e) {
            logger.warn("Erreur statistiques Elasticsearch: {}", e.getMessage());
            return new JobExecutionStats(0, 0, 0);
        }
    }

    /**
     * Statistiques d'execution
     */
    public static class JobExecutionStats {
        private final long total;
        private final long completed;
        private final long failed;
        private final double successRate;

        public JobExecutionStats(long total, long completed, long failed) {
            this.total = total;
            this.completed = completed;
            this.failed = failed;
            this.successRate = total > 0 ? (double) completed / total * 100 : 0;
        }

        public long getTotal() { return total; }
        public long getCompleted() { return completed; }
        public long getFailed() { return failed; }
        public double getSuccessRate() { return successRate; }

        @Override
        public String toString() {
            return String.format("Stats{total=%d, completed=%d, failed=%d, successRate=%.1f%%}",
                    total, completed, failed, successRate);
        }
    }
}
