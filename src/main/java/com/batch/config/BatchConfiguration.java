package com.batch.config;

import org.springframework.batch.core.configuration.annotation.EnableBatchProcessing;
import org.springframework.boot.autoconfigure.domain.EntityScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.jpa.repository.config.EnableJpaRepositories;
import org.springframework.transaction.annotation.EnableTransactionManagement;

/**
 * BatchConfiguration - Configuration globale du contexte Batch
 * 
 * Active:
 * - Processing batch
 * - JPA/Hibernate
 * - Gestion des transactions
 */
@Configuration
@EnableBatchProcessing
@EnableTransactionManagement
@EntityScan(basePackages = "com.batch.entity")
@EnableJpaRepositories(basePackages = "com.batch.repository")
public class BatchConfiguration {
    // La configuration détaillée des jobs est dans ProductBatchConfiguration
}
