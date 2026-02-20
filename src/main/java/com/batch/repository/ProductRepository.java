package com.batch.repository;

import com.batch.entity.Product;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.Optional;

/**
 * ProductRepository - Accès aux données pour l'entité Product
 */
@Repository
public interface ProductRepository extends JpaRepository<Product, Long> {
    
    Optional<Product> findByCode(String code);
    
    long deleteByBatchId(String batchId);
}
