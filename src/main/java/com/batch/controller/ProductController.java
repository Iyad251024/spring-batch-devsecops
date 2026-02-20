package com.batch.controller;

import com.batch.entity.Product;
import com.batch.repository.ProductRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * ProductController - API REST pour consulter les produits en base
 */
@RestController
@RequestMapping("/api/products")
public class ProductController {

    @Autowired
    private ProductRepository productRepository;

    @GetMapping
    public Map<String, Object> getAllProducts() {
        List<Product> products = productRepository.findAll();
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("count", products.size());
        response.put("products", products);
        return response;
    }

    @GetMapping("/{id}")
    public Product getProduct(@PathVariable Long id) {
        return productRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Product not found: " + id));
    }

    @GetMapping("/code/{code}")
    public Product getByCode(@PathVariable String code) {
        return productRepository.findByCode(code)
                .orElseThrow(() -> new RuntimeException("Product not found: " + code));
    }

    @GetMapping("/count")
    public Map<String, Long> count() {
        return Map.of("totalProducts", productRepository.count());
    }
}
