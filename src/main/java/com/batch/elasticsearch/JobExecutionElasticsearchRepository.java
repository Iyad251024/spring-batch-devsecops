package com.batch.elasticsearch;

import org.springframework.data.elasticsearch.repository.ElasticsearchRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;

/**
 * JobExecutionElasticsearchRepository - Repository Elasticsearch pour les executions batch
 * 
 * Fournit des methodes de recherche pour:
 * - Historique des executions par job
 * - Filtrage par statut (COMPLETED, FAILED)
 * - Recherche par plage temporelle
 * - Analyse des erreurs
 */
@Repository
public interface JobExecutionElasticsearchRepository extends ElasticsearchRepository<JobExecutionDocument, String> {

    /**
     * Trouver toutes les executions d'un job par nom
     */
    List<JobExecutionDocument> findByJobNameOrderByStartTimeDesc(String jobName);

    /**
     * Trouver les executions par statut
     */
    List<JobExecutionDocument> findByStatus(String status);

    /**
     * Trouver les executions entre deux dates
     */
    List<JobExecutionDocument> findByStartTimeBetween(LocalDateTime start, LocalDateTime end);

    /**
     * Trouver les executions en erreur
     */
    List<JobExecutionDocument> findByStatusAndJobName(String status, String jobName);

    /**
     * Trouver les dernieres executions (top N)
     */
    List<JobExecutionDocument> findTop10ByOrderByStartTimeDesc();

    /**
     * Trouver les executions par environnement
     */
    List<JobExecutionDocument> findByEnvironment(String environment);

    /**
     * Compter les executions par statut
     */
    long countByStatus(String status);
}
