package com.batch.listener;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.batch.core.SkipListener;
import org.springframework.stereotype.Component;

/**
 * SkipListener - Gestion des skip (items ignorés)
 */
@Component
public class ProductSkipListener implements SkipListener<Object, Object> {

    private static final Logger logger = LoggerFactory.getLogger(ProductSkipListener.class);

    @Override
    public void onSkipInRead(Throwable t) {
        logger.warn("Skip en lecture: {}", t.getMessage());
    }

    @Override
    public void onSkipInWrite(Object item, Throwable t) {
        logger.warn("Skip en écriture pour l'item {}: {}", item, t.getMessage());
    }

    @Override
    public void onSkipInProcess(Object item, Throwable t) {
        logger.warn("Skip en traitement pour l'item {}: {}", item, t.getMessage());
    }
}
