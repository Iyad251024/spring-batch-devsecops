package com.batch.elasticsearch;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.batch.core.BatchStatus;
import org.springframework.batch.core.JobExecution;
import org.springframework.batch.core.JobExecutionListener;
import org.springframework.batch.core.StepExecution;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

/**
 * ElasticsearchJobExecutionListener - Listener qui indexe automatiquement
 * les executions de jobs dans Elasticsearch.
 * 
 * Indexe:
 * - Job name, execution ID
 * - Start time, end time, duration
 * - Status (COMPLETED, FAILED, etc.)
 * - Records processed (read, write, skip, filter)
 * - Errors et exceptions
 * 
 * Compatible: Audit secteur public (GIP MDS), Kibana dashboards
 */
@Component
public class ElasticsearchJobExecutionListener implements JobExecutionListener {

    private static final Logger logger = LoggerFactory.getLogger(ElasticsearchJobExecutionListener.class);

    private final JobExecutionService jobExecutionService;

    public ElasticsearchJobExecutionListener(JobExecutionService jobExecutionService) {
        this.jobExecutionService = jobExecutionService;
    }

    @Override
    public void beforeJob(JobExecution jobExecution) {
        logger.info("[ES] Job demarre - Sera indexe apres completion: {}",
                jobExecution.getJobInstance().getJobName());
    }

    @Override
    public void afterJob(JobExecution jobExecution) {
        try {
            JobExecutionDocument document = buildDocument(jobExecution);
            jobExecutionService.indexJobExecution(document);
            logger.info("[ES] Job execution indexee: job={}, status={}, duration={}ms",
                    document.getJobName(),
                    document.getStatus(),
                    document.getDurationMs());
        } catch (Exception e) {
            logger.warn("[ES] Impossible d'indexer l'execution du job dans Elasticsearch: {}",
                    e.getMessage());
            // Ne pas faire echouer le job si l'indexation echoue
        }
    }

    /**
     * Construire le document Elasticsearch a partir de l'execution du job
     */
    private JobExecutionDocument buildDocument(JobExecution jobExecution) {
        JobExecutionDocument doc = new JobExecutionDocument();

        // Metadata du job
        doc.setJobName(jobExecution.getJobInstance().getJobName());
        doc.setExecutionId(jobExecution.getId());
        doc.setJobInstanceId(jobExecution.getJobInstance().getInstanceId());

        // Timestamps
        if (jobExecution.getStartTime() != null) {
            doc.setStartTime(jobExecution.getStartTime());
        }
        if (jobExecution.getEndTime() != null) {
            doc.setEndTime(jobExecution.getEndTime());
        }

        // Duration
        if (jobExecution.getStartTime() != null && jobExecution.getEndTime() != null) {
            long durationMs = ChronoUnit.MILLIS.between(
                    jobExecution.getStartTime(),
                    jobExecution.getEndTime()
            );
            doc.setDurationMs(durationMs);
        }

        // Status
        doc.setStatus(jobExecution.getStatus().toString());
        doc.setExitCode(jobExecution.getExitStatus().getExitCode());
        doc.setExitDescription(jobExecution.getExitStatus().getExitDescription());

        // Agreger les metriques de tous les steps
        int totalRead = 0;
        int totalWrite = 0;
        int totalSkip = 0;
        int totalFilter = 0;
        int totalCommit = 0;
        int totalRollback = 0;
        int totalReadSkip = 0;
        int totalProcessSkip = 0;
        int totalWriteSkip = 0;

        for (StepExecution stepExecution : jobExecution.getStepExecutions()) {
            totalRead += stepExecution.getReadCount();
            totalWrite += stepExecution.getWriteCount();
            totalSkip += stepExecution.getSkipCount();
            totalFilter += stepExecution.getFilterCount();
            totalCommit += stepExecution.getCommitCount();
            totalRollback += stepExecution.getRollbackCount();
            totalReadSkip += stepExecution.getReadSkipCount();
            totalProcessSkip += stepExecution.getProcessSkipCount();
            totalWriteSkip += stepExecution.getWriteSkipCount();
        }

        doc.setReadCount(totalRead);
        doc.setWriteCount(totalWrite);
        doc.setSkipCount(totalSkip);
        doc.setFilterCount(totalFilter);
        doc.setCommitCount(totalCommit);
        doc.setRollbackCount(totalRollback);
        doc.setReadSkipCount(totalReadSkip);
        doc.setProcessSkipCount(totalProcessSkip);
        doc.setWriteSkipCount(totalWriteSkip);

        // Errors
        List<String> errors = new ArrayList<>();
        if (jobExecution.getStatus() == BatchStatus.FAILED) {
            for (Throwable ex : jobExecution.getAllFailureExceptions()) {
                errors.add(ex.getClass().getSimpleName() + ": " + ex.getMessage());
            }
        }
        doc.setErrors(errors);
        doc.setErrorCount(errors.size());

        return doc;
    }
}
