USE forest_guardian;

-- 初始化 5 条火情事件：前 3 条用内置图（每条不同），后 2 条用 server 图片（需在 uploads 中放 seed_4.jpg、seed_5.jpg）
INSERT INTO fire_events (id, time, lat, lng, level, source, `desc`, status, created_by, image_path) VALUES
('e_seed_1', UNIX_TIMESTAMP(NOW())*1000, 31.23, 121.47, 1, '巡护', '北坡发现烟点', '待核实', 'admin', 'forest_tower'),
('e_seed_2', UNIX_TIMESTAMP(NOW())*1000 - 3600000, 30.58, 114.31, 2, '无人机', '红外热源报警', '待核实', 'admin', 'forest_scene'),
('e_seed_3', UNIX_TIMESTAMP(NOW())*1000 - 7200000, 28.12, 112.59, 1, '传感器', '传感器温度异常', '处理中', 'admin', 'forest_panorama'),
('e_seed_4', UNIX_TIMESTAMP(NOW())*1000 - 10800000, 29.55, 106.58, 3, '巡护', '巡护员上报火情', '待核实', 'admin', 'uploads/seed_4.jpg'),
('e_seed_5', UNIX_TIMESTAMP(NOW())*1000 - 14400000, 32.06, 118.80, 2, '无人机', '无人机巡检发现', '已解除', 'admin', 'uploads/seed_5.jpg');

UPDATE users SET name = '演示管理员' WHERE account = 'admin' AND (name IS NULL OR name = '');
