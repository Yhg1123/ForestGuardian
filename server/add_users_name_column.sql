-- 为已存在的 users 表补充 name 列（编辑账号功能需要）
-- 若执行报错 "Duplicate column name 'name'"，说明已有该列，可忽略。
USE forest_guardian;
ALTER TABLE users ADD COLUMN name VARCHAR(64) NOT NULL DEFAULT '' COMMENT '授权人姓名' AFTER password;
