package com.batch.config;

import com.batch.entity.Product;
import com.batch.elasticsearch.ElasticsearchJobExecutionListener;
import com.batch.listener.ProductJobListener;
import com.batch.listener.ProductSkipListener;
import com.batch.processor.ProductItemProcessor;
import com.batch.repository.ProductRepository;
import org.springframework.batch.core.Job;
import org.springframework.batch.core.Step;
import org.springframework.batch.core.job.builder.JobBuilder;
import org.springframework.batch.core.launch.support.RunIdIncrementer;
import org.springframework.batch.core.repository.JobRepository;
import org.springframework.batch.core.step.builder.StepBuilder;
import org.springframework.batch.item.ItemProcessor;
import org.springframework.batch.item.ItemReader;
import org.springframework.batch.item.ItemWriter;
import org.springframework.batch.item.database.JpaItemWriter;
import org.springframework.batch.item.file.FlatFileItemReader;
import org.springframework.batch.item.file.mapping.BeanWrapperFieldSetMapper;
import org.springframework.batch.item.file.mapping.DefaultLineMapper;
import org.springframework.batch.item.file.transform.DelimitedLineTokenizer;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.PlatformTransactionManager;
import jakarta.persistence.EntityManagerFactory;

/**
 * ProductBatchConfiguration - Configuration du Job Batch pour les Produits
 * 
 * Pipeline:
 * 1. Lecture: Fichier CSV
 * 2. Traitement: ItemProcessor avec validation
 * 3. Écriture: Base H2 via JPA
 */
@Configuration
public class ProductBatchConfiguration {

    @Value("${batch.file.input:/data/products.csv}")
    private String inputFilePath;

    @Value("${batch.chunk.size:10}")
    private int chunkSize;

    /**
     * Reader - Lit le fichier CSV
     */
    @Bean
    public ItemReader<Product> productItemReader() {
        FlatFileItemReader<Product> reader = new FlatFileItemReader<>();
        
        // Configuration du fichier source
        Resource inputResource = new FileSystemResource(inputFilePath);
        reader.setResource(inputResource);
        reader.setLinesToSkip(1); // Skip header
        
        // Configuration du mappage CSV -> Product
        DefaultLineMapper<Product> lineMapper = new DefaultLineMapper<>();
        
        DelimitedLineTokenizer tokenizer = new DelimitedLineTokenizer();
        tokenizer.setNames("code", "name", "description", "price", "quantity");
        tokenizer.setDelimiter(",");
        
        BeanWrapperFieldSetMapper<Product> fieldSetMapper = new BeanWrapperFieldSetMapper<>();
        fieldSetMapper.setTargetType(Product.class);
        
        lineMapper.setLineTokenizer(tokenizer);
        lineMapper.setFieldSetMapper(fieldSetMapper);
        reader.setLineMapper(lineMapper);
        
        return reader;
    }

    /**
     * Writer - Écriture en base H2
     */
    @Bean
    public ItemWriter<Product> productItemWriter(EntityManagerFactory entityManagerFactory) {
        JpaItemWriter<Product> writer = new JpaItemWriter<>();
        writer.setEntityManagerFactory(entityManagerFactory);
        return writer;
    }

    /**
     * Step - Étape du batch
     */
    @Bean
    public Step productStep(
            JobRepository jobRepository,
            PlatformTransactionManager transactionManager,
            ItemReader<Product> productItemReader,
            ItemProcessor<Product, Product> productItemProcessor,
            ItemWriter<Product> productItemWriter,
            ProductJobListener productJobListener,
            ProductSkipListener productSkipListener) {
        
        return new StepBuilder("productStep", jobRepository)
                .<Product, Product>chunk(chunkSize)
                .reader(productItemReader)
                .processor(productItemProcessor)
                .writer(productItemWriter)
                .faultTolerant()
                .skipLimit(10) // Tolérer 10 skip max
                .skip(IllegalArgumentException.class) // Skip les items invalides
                .listener(productSkipListener)
                .transactionManager(transactionManager)
                .build();
    }

    /**
     * Job - Pipeline complet
     */
    @Bean
    public Job productImportJob(
            JobRepository jobRepository,
            Step productStep,
            ProductJobListener productJobListener,
            ElasticsearchJobExecutionListener elasticsearchJobExecutionListener) {
        
        return new JobBuilder("productImportJob", jobRepository)
                .incrementer(new RunIdIncrementer())
                .listener(productJobListener)
                .listener(elasticsearchJobExecutionListener)
                .flow(productStep)
                .end()
                .build();
    }
}
