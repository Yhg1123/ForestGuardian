-- 巡护人员、处置人员、观察员：初始账号与本人汇报事件（管理用户页不展示这三类账号）
USE forest_guardian;

-- 1. 确保 users 表有 role 列（若未执行 add_users_role_column.sql 请先执行）
-- ALTER TABLE users ADD COLUMN role VARCHAR(32) NOT NULL DEFAULT 'COMMAND' COMMENT 'COMMAND/PATROL/DISPATCH/VIEWER' AFTER email;

-- 2. 插入三个身份账号（密码均为 123456，仅用于登录后选身份，不在「管理用户」中展示）
INSERT INTO users (account, password, name, phone, email, role) VALUES
('patrol1', '123456', '巡护人员', '', '', 'PATROL'),
('dispatch1', '123456', '处置人员', '', '', 'DISPATCH'),
('viewer1', '123456', '观察员', '', '', 'VIEWER')
ON DUPLICATE KEY UPDATE role = VALUES(role), name = VALUES(name);

-- 3. 为三个身份各插入若干条「本人汇报」事件（created_by 对应账号）
INSERT INTO fire_events (id, time, lat, lng, level, source, `desc`, status, created_by, image_path) VALUES
-- 巡护人员 patrol1 的汇报
('e_patrol_1', UNIX_TIMESTAMP(NOW())*1000 - 3600000, 31.20, 121.45, 1, '巡护', '北线巡护发现烟点', '待核实', 'patrol1', 'forest_tower'),
('e_patrol_2', UNIX_TIMESTAMP(NOW())*1000 - 7200000, 31.18, 121.42, 2, '巡护', '东南坡异常热源', '处理中', 'patrol1', 'forest_scene'),
-- 处置人员 dispatch1 的汇报
('e_dispatch_1', UNIX_TIMESTAMP(NOW())*1000 - 1800000, 30.60, 114.30, 2, '无人机', '无人机发现明火', '处理中', 'dispatch1', 'forest_panorama'),
('e_dispatch_2', UNIX_TIMESTAMP(NOW())*1000 - 5400000, 30.55, 114.28, 1, '巡护', '现场处置完成', '已解除', 'dispatch1', 'forest_tower'),
-- 观察员 viewer1 的汇报
('e_viewer_1', UNIX_TIMESTAMP(NOW())*1000 - 900000, 28.15, 112.58, 1, '巡护', '徒步发现零星烟点', '待核实', 'viewer1', 'forest_scene'),
('e_viewer_2', UNIX_TIMESTAMP(NOW())*1000 - 4500000, 28.10, 112.55, 1, '巡护', '观察点未见复燃', '已解除', 'viewer1', 'forest_panorama')
ON DUPLICATE KEY UPDATE `desc` = VALUES(`desc`), status = VALUES(status), created_by = VALUES(created_by);

-- 4. 确保 admin 为指挥中心
UPDATE users SET role = 'COMMAND' WHERE account = 'admin';
