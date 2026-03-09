# 本机 MySQL 后端（ForestGuardian 两端同步）

无需华为云，用本机 MySQL + Node 提供 REST API，手机端与指挥中心（TV）从同一数据库读写，数据一致。

## 1. 准备 MySQL

- 本机已安装 MySQL（如 5.7 / 8.0）。
- 创建库和表（在项目根目录执行，或把 `init.sql` 内容复制到客户端执行）：

```bash
cd server
mysql -u root -p < init.sql
```

或在 MySQL 客户端中执行 `init.sql` 中的 SQL。

**协同设备表（可选）**：若需 App「协同设备」页从数据库拉取/增删设备，请再执行：

```bash
mysql -u root -p forest_guardian < create_collab_devices.sql
```

会创建 `collab_devices` 表并插入 5 条预设设备（无人机、巡护/处置人员手表、指挥中心 TV、观察员手表）。

**三个身份初始数据（巡护/处置/观察员账号不在「管理用户」中展示）**：

1. 先执行（为 `users` 表增加 `role` 列，管理用户接口只返回指挥中心账号）：
```bash
mysql -u root -p forest_guardian < add_users_role_column.sql
```
若表已存在且已有 `role` 列，可跳过或注释掉其中的 `ALTER TABLE` 再执行。

2. 再执行（插入巡护/处置/观察员账号及各自「本人汇报」事件）：
```bash
mysql -u root -p forest_guardian < seed_three_roles.sql
```
执行后可用账号：`patrol1`/`dispatch1`/`viewer1` 密码均为 `123456`，登录后选择对应身份即可看到本人汇报数据；这些账号不会出现在指挥中心的「管理用户」列表中。

## 2. 启动后端

```bash
cd server
cp .env.example .env
# 编辑 .env，填写 DB_PASSWORD 等
npm install
npm start
```

服务默认运行在 `http://0.0.0.0:3000`，本机访问：`http://localhost:3000/api/events`。

## 3. App 配置本机地址

- 打开 `entry/src/main/ets/data/ApiConfig.ets`。
- 将 `BASE_URL` 改为你电脑的地址（**不要**带末尾斜杠），例如：
  - **模拟器**：`http://10.0.2.2:3000`（Android 模拟器访问宿主机的惯例；鸿蒙模拟器若不同请试本机局域网 IP）
  - **真机与电脑同 WiFi**：`http://192.168.x.x:3000`（`192.168.x.x` 为电脑的局域网 IP，可在电脑上运行 `ipconfig` 或 `ifconfig` 查看）
- 保存后重新编译运行 App。

## 4. 接口说明

| 方法 | 路径 | 说明 |
|------|------|------|
| GET  | /api/events | 拉取事件列表 |
| POST | /api/events | 新增事件（body: lat, lng, level, source, desc） |
| PUT  | /api/events/:id/status | 更新状态（body: { "status": "待核实" \| "处理中" \| "已解除" }） |
| GET  | /api/devices | 拉取协同设备列表 |
| POST | /api/devices | 添加设备（body: { "id": "设备ID", "name": "可选显示名" }） |
| DELETE | /api/devices/:id | 移除设备 |
| PUT  | /api/devices/refresh | 刷新各设备心跳时间（重连时用） |

当 `ApiConfig.BASE_URL` 为空时，App 仍使用**分布式 KV** 同步，不请求本后端。

## 5. 初始化事件与种子图片

执行 `seed_initial_events.sql` 可插入 5 条演示事件，每条对应不同图片路径（`uploads/seed_1.jpg`～`uploads/seed_5.jpg`）。请将 5 张**不同的**图片放入 `server/uploads` 并命名为 `seed_1.jpg`、`seed_2.jpg`、…、`seed_5.jpg`，这样事件详情页会显示对应图片。

**角色与数据可见性**：巡护/处置/观察员在 App 内仅能看到「本人汇报数据」（按 `created_by` 与当前登录账号一致过滤）；指挥中心可见全部事件与总数。导入新事件时请为每条数据设置 `created_by`（如 `'admin'` 或对应用户账号），以便与 App 同步后按角色正确展示。
