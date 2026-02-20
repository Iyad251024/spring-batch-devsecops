package com.batch.entity;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.BeforeEach;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Test unitaire pour l'entité Product
 */
public class ProductTest {

    private Product product;

    @BeforeEach
    public void setUp() {
        product = new Product();
    }

    @Test
    public void testProductCreation() {
        product.setCode("TEST001");
        product.setName("Test Product");
        product.setDescription("Test Description");
        product.setPrice(new BigDecimal("99.99"));
        product.setQuantity(10);

        assertEquals("TEST001", product.getCode());
        assertEquals("Test Product", product.getName());
        assertEquals(new BigDecimal("99.99"), product.getPrice());
        assertEquals(10, product.getQuantity());
    }

    @Test
    public void testProductAudit() {
        product.prePersist();
        
        assertNotNull(product.getCreatedAt());
        assertNotNull(product.getUpdatedAt());
        assertEquals(product.getCreatedAt(), product.getUpdatedAt());
    }

    @Test
    public void testProductUpdate() {
        product.prePersist();
        LocalDateTime createdTime = product.getCreatedAt();
        
        try {
            Thread.sleep(100);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
        
        product.setName("Updated Name");
        product.preUpdate();
        
        assertEquals(createdTime, product.getCreatedAt());
        assertTrue(product.getUpdatedAt().isAfter(createdTime));
    }

    @Test
    public void testProductToString() {
        product.setCode("TEST001");
        product.setName("Test");
        product.setPrice(new BigDecimal("99.99"));
        product.setQuantity(10);
        
        String result = product.toString();
        assertTrue(result.contains("TEST001"));
        assertTrue(result.contains("Test"));
    }
}
