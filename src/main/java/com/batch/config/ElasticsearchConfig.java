package com.batch.config;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.elasticsearch.repository.config.EnableElasticsearchRepositories;

/**
 * ElasticsearchConfig - Configuration Elasticsearch pour Spring Batch
 * 
 * Active les repositories Elasticsearch et configure la connexion.
 * Desactivable via propriete spring.elasticsearch.enabled=false
 * 
 * Compatible: OVH Cloud, Secteur Public (GIP MDS)
 */
@Configuration
@EnableElasticsearchRepositories(basePackages = "com.batch.elasticsearch")
@ConditionalOnProperty(name = "spring.elasticsearch.enabled", havingValue = "true", matchIfMissing = true)
public class ElasticsearchConfig {
    // La configuration de connexion est geree via application.yml
    // spring.elasticsearch.uris=http://localhost:9200
}
