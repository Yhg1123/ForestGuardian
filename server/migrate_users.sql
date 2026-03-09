-- 指挥中心发放的账号表（若 init.sql 已包含可跳过）
USE forest_guardian;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  account VARCHAR(64) NOT NULL UNIQUE COMMENT '账号',
  password VARCHAR(128) NOT NULL COMMENT '密码',
  name VARCHAR(64) NOT NULL DEFAULT '' COMMENT '授权人姓名',
  phone VARCHAR(32) NOT NULL DEFAULT '' COMMENT '被授权人电话',
  email VARCHAR(128) NOT NULL DEFAULT '' COMMENT '被授权人邮箱',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='指挥中心发放的登录账号';

-- 若表已存在但缺少 name 列，执行下面这行：
-- ALTER TABLE users ADD COLUMN name VARCHAR(64) NOT NULL DEFAULT '' COMMENT '授权人姓名' AFTER password;
