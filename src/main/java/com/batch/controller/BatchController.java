package com.batch.controller;

import org.springframework.batch.core.*;
import org.springframework.batch.core.explore.JobExplorer;
import org.springframework.batch.core.launch.JobLauncher;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;
import java.util.stream.Collectors;

/**
 * BatchController - Lancer et surveiller les jobs batch via REST
 */
@RestController
@RequestMapping("/api/batch")
public class BatchController {

    @Autowired
    private JobLauncher jobLauncher;

    @Autowired
    private Job productImportJob;

    @Autowired
    private JobExplorer jobExplorer;

    /**
     * POST /api/batch/run - Lance le job batch
     */
    @PostMapping("/run")
    public Map<String, Object> runJob() {
        Map<String, Object> response = new LinkedHashMap<>();
        try {
            JobParameters params = new JobParametersBuilder()
                    .addString("timestamp", LocalDateTime.now().toString())
                    .toJobParameters();

            JobExecution execution = jobLauncher.run(productImportJob, params);

            response.put("status", "STARTED");
            response.put("jobExecutionId", execution.getId());
            response.put("jobName", execution.getJobInstance().getJobName());
            response.put("batchStatus", execution.getStatus().toString());
            response.put("startTime", execution.getStartTime() != null ? execution.getStartTime().toString() : null);
            response.put("endTime", execution.getEndTime() != null ? execution.getEndTime().toString() : null);

            // Step details
            List<Map<String, Object>> steps = execution.getStepExecutions().stream()
                    .map(step -> {
                        Map<String, Object> s = new LinkedHashMap<>();
                        s.put("stepName", step.getStepName());
                        s.put("status", step.getStatus().toString());
                        s.put("readCount", step.getReadCount());
                        s.put("writeCount", step.getWriteCount());
                        s.put("skipCount", step.getSkipCount());
                        s.put("commitCount", step.getCommitCount());
                        return s;
                    })
                    .collect(Collectors.toList());
            response.put("steps", steps);

            if (execution.getStatus() == BatchStatus.FAILED) {
                List<String> errors = execution.getAllFailureExceptions().stream()
                        .map(Throwable::getMessage)
                        .collect(Collectors.toList());
                response.put("errors", errors);
            }

        } catch (Exception e) {
            response.put("status", "ERROR");
            response.put("message", e.getMessage());
        }
        return response;
    }

    /**
     * GET /api/batch/status - Historique des exécutions
     */
    @GetMapping("/status")
    public Map<String, Object> getStatus() {
        Map<String, Object> response = new LinkedHashMap<>();
        List<String> jobNames = jobExplorer.getJobNames();
        response.put("registeredJobs", jobNames);

        List<Map<String, Object>> executions = new ArrayList<>();
        for (String name : jobNames) {
            List<JobInstance> instances = jobExplorer.getJobInstances(name, 0, 10);
            for (JobInstance instance : instances) {
                for (JobExecution exec : jobExplorer.getJobExecutions(instance)) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("jobName", name);
                    m.put("executionId", exec.getId());
                    m.put("status", exec.getStatus().toString());
                    m.put("startTime", exec.getStartTime() != null ? exec.getStartTime().toString() : null);
                    m.put("endTime", exec.getEndTime() != null ? exec.getEndTime().toString() : null);
                    m.put("exitCode", exec.getExitStatus().getExitCode());

                    List<Map<String, Object>> steps = exec.getStepExecutions().stream()
                            .map(step -> {
                                Map<String, Object> s = new LinkedHashMap<>();
                                s.put("stepName", step.getStepName());
                                s.put("status", step.getStatus().toString());
                                s.put("readCount", step.getReadCount());
                                s.put("writeCount", step.getWriteCount());
                                s.put("skipCount", step.getSkipCount());
                                return s;
                            })
                            .collect(Collectors.toList());
                    m.put("steps", steps);
                    executions.add(m);
                }
            }
        }
        response.put("executions", executions);
        return response;
    }
}
