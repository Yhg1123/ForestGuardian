-- 协同设备表：无人机、巡护/处置人员手表、指挥中心 TV、观察员手表等，与 App 协同设备页一致
-- 执行：mysql -u root -p forest_guardian < create_collab_devices.sql

USE forest_guardian;

CREATE TABLE IF NOT EXISTS collab_devices (
  id VARCHAR(64) PRIMARY KEY COMMENT '设备ID，如 dev_192_168_1_101',
  name VARCHAR(256) NOT NULL COMMENT '显示名称，如 无人机 (192.168.1.101)',
  online TINYINT(1) NOT NULL DEFAULT 1 COMMENT '是否在线 0否 1是',
  last_heartbeat BIGINT NOT NULL DEFAULT 0 COMMENT '最后心跳时间戳 ms',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='协同设备表';

-- 初始化 5 条预设设备（与 App 内展示一致）
INSERT INTO collab_devices (id, name, online, last_heartbeat) VALUES
('dev_192_168_1_101', '无人机 (192.168.1.101)', 1, UNIX_TIMESTAMP(NOW())*1000 - 49000),
('dev_192_168_1_102', '巡护人员李明带的手表 (192.168.1.102)', 1, UNIX_TIMESTAMP(NOW())*1000 - 60000),
('dev_192_168_1_103', '处置人员王强的手表 (192.168.1.103)', 0, UNIX_TIMESTAMP(NOW())*1000 - 540000),
('dev_192_168_1_104', '指挥中心的TV (192.168.1.104)', 1, UNIX_TIMESTAMP(NOW())*1000 - 15000),
('dev_192_168_1_105', '观察员的手表 (192.168.1.105)', 1, UNIX_TIMESTAMP(NOW())*1000 - 20000)
ON DUPLICATE KEY UPDATE name = VALUES(name), online = VALUES(online), last_heartbeat = VALUES(last_heartbeat);
