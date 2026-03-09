-- 为 users 表增加 role：COMMAND=指挥中心，PATROL=巡护人员，DISPATCH=处置人员，VIEWER=观察员；管理用户页只展示指挥中心账号
USE forest_guardian;

-- 若已存在 role 列可跳过本文件
ALTER TABLE users ADD COLUMN role VARCHAR(32) NOT NULL DEFAULT 'COMMAND' COMMENT 'COMMAND/PATROL/DISPATCH/VIEWER' AFTER email;

UPDATE users SET role = 'COMMAND' WHERE role IS NULL OR role = '';
