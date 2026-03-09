-- 事件火势风险表：每个事件一条，系统自动评估并更新
-- 执行：mysql -u root -p forest_guardian < create_event_risk.sql

USE forest_guardian;

CREATE TABLE IF NOT EXISTS event_risk (
  event_id VARCHAR(64) PRIMARY KEY COMMENT '关联 fire_events.id',
  risk_score INT NOT NULL DEFAULT 0 COMMENT '风险总分 0-100',
  level_score DOUBLE NOT NULL DEFAULT 0 COMMENT '等级得分',
  wind_score DOUBLE NOT NULL DEFAULT 0 COMMENT '风速(模拟)得分',
  wind_value INT NOT NULL DEFAULT 5 COMMENT '风速模拟值 0-10',
  humidity_score DOUBLE NOT NULL DEFAULT 0 COMMENT '湿度(模拟)得分',
  humidity_value INT NOT NULL DEFAULT 5 COMMENT '湿度模拟值 0-10',
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_event_risk_event FOREIGN KEY (event_id) REFERENCES fire_events(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='事件火势风险（按事件存储，系统自动评估）';
