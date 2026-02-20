package com.batch.processor;

import com.batch.entity.Product;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.BeforeEach;

import java.math.BigDecimal;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Test unitaire pour ProductItemProcessor
 */
public class ProductItemProcessorTest {

    private ProductItemProcessor processor;
    private Product product;

    @BeforeEach
    public void setUp() {
        processor = new ProductItemProcessor();
        product = new Product();
    }

    @Test
    public void testProcessValidProduct() throws Exception {
        product.setCode("test001 ");  // Avec espaces
        product.setName("  Test Product  ");
        product.setPrice(new BigDecimal("99.99"));
        product.setQuantity(10);

        Product result = processor.process(product);

        assertEquals("TEST001", result.getCode());
        assertEquals("Test Product", result.getName());
        assertNotNull(result.getBatchId());
    }

    @Test
    public void testProcessProductWithNegativePrice() {
        product.setCode("test001");
        product.setName("Test Product");
        product.setPrice(new BigDecimal("-10.00"));
        product.setQuantity(10);

        assertThrows(IllegalArgumentException.class, () -> processor.process(product));
    }

    @Test
    public void testProcessProductWithNegativeQuantity() {
        product.setCode("test001");
        product.setName("Test Product");
        product.setPrice(new BigDecimal("99.99"));
        product.setQuantity(-5);

        assertThrows(IllegalArgumentException.class, () -> processor.process(product));
    }

    @Test
    public void testProcessProductWithNullPrice() {
        product.setCode("test001");
        product.setName("Test Product");
        product.setPrice(null);
        product.setQuantity(10);

        assertThrows(IllegalArgumentException.class, () -> processor.process(product));
    }

    @Test
    public void testProcessProductWithZeroPrice() throws Exception {
        product.setCode("test001");
        product.setName("Test Product");
        product.setPrice(BigDecimal.ZERO);
        product.setQuantity(10);

        assertThrows(IllegalArgumentException.class, () -> processor.process(product));
    }
}
