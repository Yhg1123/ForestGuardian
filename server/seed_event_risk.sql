-- 为已有事件生成初始风险数据（每个事件不同 wind_value/humidity_value，得分不同）
-- 先执行 create_event_risk.sql 建表，再执行本文件；或直接运行 run_event_risk_seed.bat
-- 执行：mysql -u root -p forest_guardian < seed_event_risk.sql

USE forest_guardian;

-- 为 fire_events 中尚无风险记录的事件插入初始风险（公式与前端一致）
INSERT INTO event_risk (event_id, risk_score, level_score, wind_score, humidity_score, wind_value, humidity_value)
SELECT e.id,
  LEAST(100, ROUND((e.level * 28) + ((10 - LEAST(10, 3 + (e.level * 2 + 1) % 5)) * 3) + ((10 - LEAST(10, 4 + e.level % 4)) * 2))),
  e.level * 28,
  (10 - LEAST(10, 3 + (e.level * 2 + 1) % 5)) * 3,
  (10 - LEAST(10, 4 + e.level % 4)) * 2,
  3 + (e.level * 2 + 1) % 5,
  4 + e.level % 4
FROM fire_events e
WHERE NOT EXISTS (SELECT 1 FROM event_risk r WHERE r.event_id = e.id);
