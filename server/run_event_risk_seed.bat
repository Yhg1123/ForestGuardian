@echo off
chcp 65001 >nul
echo 正在创建 event_risk 表并写入初始风险数据...
mysql -u root -p forest_guardian < "%~dp0create_event_risk.sql"
if %errorlevel% neq 0 ( echo 建表失败，请检查 MySQL 是否运行、forest_guardian 是否存在。 & exit /b 1 )
mysql -u root -p forest_guardian < "%~dp0seed_event_risk.sql"
if %errorlevel% neq 0 ( echo 写入初始数据失败。 & exit /b 1 )
echo 完成。event_risk 表已就绪，各事件拥有独立风险分。
