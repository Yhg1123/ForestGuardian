-- ForestGuardian 火情事件表（与 App 端 FireEvent 一致）
-- 在本机 MySQL 执行：mysql -u root -p < init.sql 或复制到客户端执行

CREATE DATABASE IF NOT EXISTS forest_guardian DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE forest_guardian;

CREATE TABLE IF NOT EXISTS fire_events (
  id VARCHAR(64) PRIMARY KEY COMMENT '事件ID，如 e_1730890123456_1',
  time BIGINT NOT NULL COMMENT '时间戳',
  lat DOUBLE NOT NULL,
  lng DOUBLE NOT NULL,
  level TINYINT NOT NULL COMMENT '1一般 2较大 3重大',
  source VARCHAR(32) NOT NULL COMMENT '巡护/无人机/传感器',
  `desc` VARCHAR(512) NOT NULL DEFAULT '',
  status VARCHAR(32) NOT NULL DEFAULT '待核实' COMMENT '待核实/处理中/已解除',
  created_by VARCHAR(64) NOT NULL DEFAULT '' COMMENT '上传人账号',
  image_path VARCHAR(256) NOT NULL DEFAULT '' COMMENT '图片资源名或路径',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='火情事件表';

-- 指挥中心发放的账号（登录用，发放时需填授权人姓名、被授权人电话、邮箱）
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  account VARCHAR(64) NOT NULL UNIQUE COMMENT '账号',
  password VARCHAR(128) NOT NULL COMMENT '密码',
  name VARCHAR(64) NOT NULL DEFAULT '' COMMENT '授权人姓名',
  phone VARCHAR(32) NOT NULL DEFAULT '' COMMENT '被授权人电话',
  email VARCHAR(128) NOT NULL DEFAULT '' COMMENT '被授权人邮箱',
  role VARCHAR(32) NOT NULL DEFAULT 'COMMAND' COMMENT 'COMMAND/PATROL/DISPATCH/VIEWER',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='指挥中心发放的登录账号';

-- 可选：插入几条测试数据
-- INSERT INTO fire_events (id, time, lat, lng, level, source, `desc`, status) VALUES
-- ('e_test_1', UNIX_TIMESTAMP()*1000, 31.23, 121.47, 1, '巡护', '北坡发现烟点', '待核实');
