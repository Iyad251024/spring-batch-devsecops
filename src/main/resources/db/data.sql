-- Données de test pour la table products
MERGE INTO products (code, name, description, price, quantity, batch_id, created_at, updated_at)
KEY (code)
VALUES 
    ('PROD001', 'Laptop Dell', 'Ordinateur portable haute performance', 1299.99, 5, 'batch-001', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('PROD002', 'Souris Logitech', 'Souris sans fil ergonomique', 29.99, 50, 'batch-001', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('PROD003', 'Clavier Mécanique', 'Clavier RGB pour gaming', 149.99, 20, 'batch-001', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('PROD004', 'Écran 4K LG', 'Moniteur 32" 4K Ultra HD', 599.99, 8, 'batch-001', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
    ('PROD005', 'Casque Audio Sony', 'Casque Bluetooth avec ANC', 249.99, 15, 'batch-001', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);
