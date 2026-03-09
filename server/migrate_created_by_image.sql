-- 为 fire_events 增加上传人、图片；为 users 增加授权人姓名（仅首次运行，重复运行可能报列已存在）
USE forest_guardian;

ALTER TABLE fire_events ADD COLUMN created_by VARCHAR(64) NOT NULL DEFAULT '' COMMENT '上传人账号';
ALTER TABLE fire_events ADD COLUMN image_path VARCHAR(256) NOT NULL DEFAULT '' COMMENT '图片资源名或路径';

ALTER TABLE users ADD COLUMN name VARCHAR(64) NOT NULL DEFAULT '' COMMENT '授权人姓名';
