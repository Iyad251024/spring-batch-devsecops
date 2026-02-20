package com.batch.listener;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.batch.core.BatchStatus;
import org.springframework.batch.core.JobExecution;
import org.springframework.batch.core.JobExecutionListener;
import org.springframework.stereotype.Component;
import java.time.temporal.ChronoUnit;

/**
 * JobExecutionListener - Listener pour les événements d'exécution du Job
 * 
 * Réagit aux événements:
 * - Avant le démarrage (beforeJob)
 * - Après la fin (afterJob)
 */
@Component
public class ProductJobListener implements JobExecutionListener {

    private static final Logger logger = LoggerFactory.getLogger(ProductJobListener.class);

    @Override
    public void beforeJob(JobExecution jobExecution) {
        logger.info("===== JOB DÉMARRÉ =====");
        logger.info("Job ID: {}", jobExecution.getJobId());
        logger.info("Nom du job: {}", jobExecution.getJobInstance().getJobName());
        logger.info("Heure de démarrage: {}", jobExecution.getStartTime());
    }

    @Override
    public void afterJob(JobExecution jobExecution) {
        logger.info("===== JOB TERMINÉ =====");
        logger.info("Statut: {}", jobExecution.getStatus());
        logger.info("Heure de fin: {}", jobExecution.getEndTime());
        
        // Calculer la durée en millisecondes
        long duration = 0;
        if (jobExecution.getStartTime() != null && jobExecution.getEndTime() != null) {
            duration = ChronoUnit.MILLIS.between(jobExecution.getStartTime(), jobExecution.getEndTime());
        }
        logger.info("Durée: {} ms", duration);

        if (jobExecution.getStatus() == BatchStatus.COMPLETED) {
            logger.info("Job complété avec succès!");
            logger.info("Items lus: {}", jobExecution.getExecutionContext().get("readCount"));
            logger.info("Items écris: {}", jobExecution.getExecutionContext().get("writeCount"));
        } else if (jobExecution.getStatus() == BatchStatus.FAILED) {
            logger.error("Job échoué!");
            jobExecution.getAllFailureExceptions().forEach(ex -> 
                logger.error("Erreur: ", ex)
            );
        }
    }
}
