package com.batch.processor;

import com.batch.entity.Product;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.batch.item.ItemProcessor;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * ProcessorItemProcessor - Transformation des items du batch
 * 
 * Responsabilités:
 * - Validation des données
 * - Transformation/enrichissement
 * - Génération d'identifiants uniques
 * - Filtrage optionnel
 */
@Component
public class ProductItemProcessor implements ItemProcessor<Product, Product> {

    private static final Logger logger = LoggerFactory.getLogger(ProductItemProcessor.class);

    @Override
    public Product process(Product product) throws Exception {
        logger.debug("Traitement du produit: {}", product.getCode());

        // Validation
        if (product.getPrice() == null || product.getPrice().compareTo(BigDecimal.ZERO) < 0) {
            logger.error("Prix invalide pour le produit {}: {}", product.getCode(), product.getPrice());
            throw new IllegalArgumentException("Le prix doit être positif: " + product.getCode());
        }

        if (product.getQuantity() == null || product.getQuantity() < 0) {
            logger.error("Quantité invalide pour le produit {}: {}", product.getCode(), product.getQuantity());
            throw new IllegalArgumentException("La quantité doit être positive: " + product.getCode());
        }

        // Normalisation du code produit (uppercase)
        product.setCode(product.getCode().trim().toUpperCase());

        // Normalisation du nom (trim)
        if (product.getName() != null) {
            product.setName(product.getName().trim());
        }

        // Attribution d'un ID batch unique
        product.setBatchId(UUID.randomUUID().toString());

        logger.info("Produit transformé avec succès: {}", product);
        return product;
    }
}
