package com.batch.elasticsearch;

import org.springframework.data.annotation.Id;
import org.springframework.data.elasticsearch.annotations.DateFormat;
import org.springframework.data.elasticsearch.annotations.Document;
import org.springframework.data.elasticsearch.annotations.Field;
import org.springframework.data.elasticsearch.annotations.FieldType;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * JobExecutionDocument - Document Elasticsearch pour indexation des executions batch
 * 
 * Indexe automatiquement:
 * - Metadata du job (nom, ID, statut)
 * - Metriques d'execution (duree, records, erreurs)
 * - Timestamps pour analyse temporelle
 * 
 * Compatible: Kibana dashboards, audit secteur public (GIP MDS)
 */
@Document(indexName = "batch-job-executions")
public class JobExecutionDocument {

    @Id
    private String id;

    @Field(type = FieldType.Keyword)
    private String jobName;

    @Field(type = FieldType.Long)
    private Long executionId;

    @Field(type = FieldType.Long)
    private Long jobInstanceId;

    @Field(type = FieldType.Date, format = DateFormat.date_hour_minute_second_millis)
    private LocalDateTime startTime;

    @Field(type = FieldType.Date, format = DateFormat.date_hour_minute_second_millis)
    private LocalDateTime endTime;

    @Field(type = FieldType.Long)
    private Long durationMs;

    @Field(type = FieldType.Keyword)
    private String status;

    @Field(type = FieldType.Keyword)
    private String exitCode;

    @Field(type = FieldType.Text)
    private String exitDescription;

    @Field(type = FieldType.Integer)
    private int readCount;

    @Field(type = FieldType.Integer)
    private int writeCount;

    @Field(type = FieldType.Integer)
    private int skipCount;

    @Field(type = FieldType.Integer)
    private int filterCount;

    @Field(type = FieldType.Integer)
    private int commitCount;

    @Field(type = FieldType.Integer)
    private int rollbackCount;

    @Field(type = FieldType.Integer)
    private int readSkipCount;

    @Field(type = FieldType.Integer)
    private int processSkipCount;

    @Field(type = FieldType.Integer)
    private int writeSkipCount;

    @Field(type = FieldType.Integer)
    private int errorCount;

    @Field(type = FieldType.Nested)
    private List<String> errors = new ArrayList<>();

    @Field(type = FieldType.Keyword)
    private String environment;

    @Field(type = FieldType.Keyword)
    private String hostname;

    @Field(type = FieldType.Date, format = DateFormat.date_hour_minute_second_millis)
    private LocalDateTime indexedAt;

    // Constructors
    public JobExecutionDocument() {
        this.indexedAt = LocalDateTime.now();
    }

    // Getters & Setters
    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getJobName() { return jobName; }
    public void setJobName(String jobName) { this.jobName = jobName; }

    public Long getExecutionId() { return executionId; }
    public void setExecutionId(Long executionId) { this.executionId = executionId; }

    public Long getJobInstanceId() { return jobInstanceId; }
    public void setJobInstanceId(Long jobInstanceId) { this.jobInstanceId = jobInstanceId; }

    public LocalDateTime getStartTime() { return startTime; }
    public void setStartTime(LocalDateTime startTime) { this.startTime = startTime; }

    public LocalDateTime getEndTime() { return endTime; }
    public void setEndTime(LocalDateTime endTime) { this.endTime = endTime; }

    public Long getDurationMs() { return durationMs; }
    public void setDurationMs(Long durationMs) { this.durationMs = durationMs; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getExitCode() { return exitCode; }
    public void setExitCode(String exitCode) { this.exitCode = exitCode; }

    public String getExitDescription() { return exitDescription; }
    public void setExitDescription(String exitDescription) { this.exitDescription = exitDescription; }

    public int getReadCount() { return readCount; }
    public void setReadCount(int readCount) { this.readCount = readCount; }

    public int getWriteCount() { return writeCount; }
    public void setWriteCount(int writeCount) { this.writeCount = writeCount; }

    public int getSkipCount() { return skipCount; }
    public void setSkipCount(int skipCount) { this.skipCount = skipCount; }

    public int getFilterCount() { return filterCount; }
    public void setFilterCount(int filterCount) { this.filterCount = filterCount; }

    public int getCommitCount() { return commitCount; }
    public void setCommitCount(int commitCount) { this.commitCount = commitCount; }

    public int getRollbackCount() { return rollbackCount; }
    public void setRollbackCount(int rollbackCount) { this.rollbackCount = rollbackCount; }

    public int getReadSkipCount() { return readSkipCount; }
    public void setReadSkipCount(int readSkipCount) { this.readSkipCount = readSkipCount; }

    public int getProcessSkipCount() { return processSkipCount; }
    public void setProcessSkipCount(int processSkipCount) { this.processSkipCount = processSkipCount; }

    public int getWriteSkipCount() { return writeSkipCount; }
    public void setWriteSkipCount(int writeSkipCount) { this.writeSkipCount = writeSkipCount; }

    public int getErrorCount() { return errorCount; }
    public void setErrorCount(int errorCount) { this.errorCount = errorCount; }

    public List<String> getErrors() { return errors; }
    public void setErrors(List<String> errors) { this.errors = errors; }

    public String getEnvironment() { return environment; }
    public void setEnvironment(String environment) { this.environment = environment; }

    public String getHostname() { return hostname; }
    public void setHostname(String hostname) { this.hostname = hostname; }

    public LocalDateTime getIndexedAt() { return indexedAt; }
    public void setIndexedAt(LocalDateTime indexedAt) { this.indexedAt = indexedAt; }

    @Override
    public String toString() {
        return "JobExecutionDocument{" +
                "id='" + id + '\'' +
                ", jobName='" + jobName + '\'' +
                ", executionId=" + executionId +
                ", status='" + status + '\'' +
                ", durationMs=" + durationMs +
                ", readCount=" + readCount +
                ", writeCount=" + writeCount +
                ", errorCount=" + errorCount +
                '}';
    }
}
