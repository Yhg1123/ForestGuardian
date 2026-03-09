USE forest_guardian;
INSERT INTO users (account, password, phone, email) VALUES ('admin', '123456', '13800138000', 'admin@demo.local')
ON DUPLICATE KEY UPDATE password='123456', phone='13800138000', email='admin@demo.local';
