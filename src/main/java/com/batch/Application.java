package com.batch;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Application Spring Batch - Point d'entrée principal
 * 
 * Configuration DevSecOps complète pour traitement batch sécurisé
 * avec trail d'audit et gestion d'erreurs robuste.
 */
@SpringBootApplication
@EnableScheduling
public class Application {

    public static void main(String[] args) {
        SpringApplication.run(Application.class, args);
    }

}
