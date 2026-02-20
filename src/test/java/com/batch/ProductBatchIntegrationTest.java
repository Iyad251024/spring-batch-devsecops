package com.batch;

import com.batch.entity.Product;
import com.batch.repository.ProductRepository;
import org.junit.jupiter.api.Test;
import org.springframework.batch.core.*;
import org.springframework.batch.test.JobLauncherTestUtils;
import org.springframework.batch.test.context.SpringBatchTest;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ClassPathResource;
import org.springframework.test.context.ActiveProfiles;

import java.io.File;
import java.io.FileWriter;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Paths;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Test d'intégration Spring Batch
 * 
 * Teste le pipeline complet:
 * - Lecture CSV
 * - Traitement avec validation
 * - Écriture en base H2
 */
@SpringBatchTest
@SpringBootTest
@ActiveProfiles("test")
public class ProductBatchIntegrationTest {

    @Autowired
    private JobLauncherTestUtils jobLauncherTestUtils;

    @Autowired
    private ProductRepository productRepository;

    /**
     * Test d'exécution du Job avec un fichier CSV valide
     */
    @Test
    public void testProductImportJobSuccess() throws Exception {
        // Préparation
        File testFile = new File("/tmp/test-products.csv");
        writeTestCsvFile(testFile);

        // Activation du job
        JobExecution jobExecution = jobLauncherTestUtils.launchJob();

        // Assertions
        assertEquals(BatchStatus.COMPLETED, jobExecution.getStatus());
        
        // Vérifier les produits en base
        long productCount = productRepository.count();
        assertTrue(productCount > 0, "Au moins un produit devrait être importé");
    }

    /**
     * Test du chunk processing
     */
    @Test
    public void testChunkProcessing() throws Exception {
        File testFile = new File("/tmp/test-products-chunk.csv");
        writeTestCsvFile(testFile);

        JobExecution jobExecution = jobLauncherTestUtils.launchJob();

        assertEquals(BatchStatus.COMPLETED, jobExecution.getStatus());
        
        // Vérifier les statistiques du step
        StepExecution stepExecution = jobExecution.getStepExecutions().iterator().next();
        assertTrue(stepExecution.getReadCount() > 0, "Devrait avoir des items lus");
        assertTrue(stepExecution.getWriteCount() > 0, "Devrait avoir des items écrits");
    }

    /**
     * Utilitaire pour créer un fichier CSV de test
     */
    private void writeTestCsvFile(File file) throws IOException {
        file.getParentFile().mkdirs();
        try (FileWriter fw = new FileWriter(file)) {
            fw.write("code,name,description,price,quantity\n");
            fw.write("INTEGR-001,Product 1,Description,99.99,10\n");
            fw.write("INTEGR-002,Product 2,Description,149.99,5\n");
        }
    }
}
