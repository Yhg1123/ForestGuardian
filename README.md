# ForestGuardian —— 基于 HarmonyOS 的分布式林火智能应急协同系统

**HarmonyOS Codelabs 挑战赛 · 鸿蒙多设备协同应用开发** 参赛作品。

基于 **HarmonyOS（ArkTS + ArkUI）Stage 模型** 开发，具备多设备适配、内容协同与分布式能力，实现跨设备无缝流转、数据实时同步、远程操控与“一次开发，多端部署”，面向林火事件上报、多端协同与指挥中心大屏场景。

---

## 项目介绍

### 系统名称与定位

**ForestGuardian（森林守护者）** 是一套基于 HarmonyOS 的**分布式林火智能应急协同系统**，面向林火监测与应急指挥场景，充分利用鸿蒙**多设备协同**与**分布式能力**，实现事件上报、多端同步、指挥大屏展示与跨设备流转。

### 技术栈与核心能力

- **技术栈**：ArkTS、ArkUI、分布式 KV 存储、startAbility 跨设备拉起、协同设备发现与选择、本机 MySQL 后端（可选）。
- **核心能力（紧扣赛题）**：
  - **跨设备无缝流转**：手机端事件详情「投屏/流转到指挥屏」可在另一台设备打开指挥中心并展示同一事件，实现跨端协同。
  - **数据共享实时同步**：火情事件列表通过分布式 KV 或本机 HTTP 后端，同账号多设备实时同步，列表与状态一致。
  - **远程操控与服务迁移**：协同设备页发现并选择目标设备，流转时在目标设备打开指挥中心并承载当前事件上下文。
  - **多设备适配与多端部署**：应用支持 **phone / tablet / tv** 三种设备类型；TV 段直接进入指挥中心大屏，手机/平板为登录→事件列表→详情→流转，体现“一次开发，多端部署”。

### 主要功能

| 功能模块       | 说明 |
|----------------|------|
| 事件列表与统计 | 首页展示火情事件列表、总数/待核实/处理中/已解除统计卡片，支持刷新、新增事件。 |
| 事件详情       | 等级、坐标、来源、状态切换、图片展示；支持「投屏/流转到指挥屏」。 |
| 协同设备       | 展示已发现设备，选择协同对象，支持位置共享与查看对方位置。 |
| 指挥中心大屏   | 三栏布局：事件列表、事件详情、火势风险卡片；支持左滑删除、多事件切换。 |
| 用户与权限     | 指挥中心发放账号（管理用户页），巡护/处置/观察员与指挥中心角色区分，TV 段可免登录进入指挥中心。 |

---

## 架构示意

```mermaid
flowchart TB
    subgraph 设备A["设备 A（手机/平板）"]
        A_UI[事件列表 / 事件详情]
        A_Store[FireEventStore]
        A_Collab[协同设备]
        A_UI --> A_Store
        A_UI --> A_Collab
    end

    subgraph 设备B["设备 B（指挥屏/TV）"]
        B_UI[指挥中心]
        B_Store[FireEventStore]
        B_UI --> B_Store
    end

    subgraph 分布式层["鸿蒙分布式能力"]
        KV[(分布式 KV)]
        StartAbility[startAbility + Want]
    end

    A_Store -->|put / subscribe| KV
    B_Store -->|put / subscribe| KV
    A_UI -->|流转: targetPage + eventId| StartAbility
    StartAbility -->|拉起并传参| 设备B
```

---

## 运行步骤

1. **环境**：DevEco Studio（推荐最新版），HarmonyOS SDK **API 12**，Stage 模型。
2. **SDK**：若未安装 API 12，请在 **File → Settings → OpenHarmony SDK** 中安装 **API 12** 及对应 Toolchains。
3. **打开工程**：使用 DevEco Studio 打开本仓库根目录，**File → Sync and Refresh Project**。
4. **连接设备**：真机（开启开发者模式、USB 调试）或模拟器。
5. **运行**：选择设备后点击 **Run** 安装并启动应用；首次运行若提示分布式数据同步权限，请允许。

### 本机 MySQL 与两端数据一致（可选）

若需手机与指挥中心（TV）共用一个数据源：

1. 在电脑上执行 `server/init.sql` 建库建表；执行 `server/add_users_role_column.sql` 为 `users` 表增加 `role` 列（发放账号功能需要）。
2. `cd server && npm i`，复制 `.env.example` 为 `.env` 并填写 MySQL 密码，`npm start` 启动后端。
3. 在 App 的 `entry/src/main/ets/data/ApiConfig.ets` 中将 `BASE_URL` 改为本机地址（如 `http://192.168.1.100:3000`，真机与电脑需同网）。
4. 重新编译运行后，事件数据从同一 MySQL 读写，多端一致。

详见 [server/README.md](server/README.md)。

---

## 演示与答辩建议

### 主流程演示

| 步骤 | 操作 | 说明 |
|------|------|------|
| 1 | 打开应用，进入首页 | 指出「鸿蒙分布式能力展示区」：分布式数据、跨端流转、设备发现。 |
| 2 | 点击「模拟数据」或新增事件 | 列表与统计卡片更新。 |
| 3 | 点击任意事件进入详情 | 展示等级、坐标、状态；可切换状态。 |
| 4 | 点击「投屏/流转到指挥屏」 | 本机或跨设备打开指挥中心，展示同一事件与火势风险。 |
| 5 | 进入「协同设备」 | 展示已发现设备，选择协同对象；可演示位置共享。 |
| 6 | 再次从详情页流转 | 若已选协同设备，另一台设备弹出指挥中心并展示同一事件。 |

### 双机同步演示（可选）

- 两台设备同网同账号，均打开应用。
- 设备 A 新增事件或修改状态 → 设备 B 列表/详情自动更新。
- 设备 A 详情页「投屏/流转」选择设备 B → 设备 B 打开指挥中心并展示同一事件。

---

## 目录结构（简要）

```
entry/src/main/ets/
├── entryability/EntryAbility.ets   # 入口，根据 Want 加载 EventList 或 CommandCenter
├── data/
│   ├── FireEventStore.ets          # 火情事件存储（内存 + 分布式 KV / HTTP 同步）
│   ├── CollaborativeDeviceStore.ets # 协同设备与当前协同对象
│   ├── ApiConfig.ets / HttpFireEventApi.ets  # 本机后端 API
│   └── LocationShareService.ets    # 位置协同
├── model/
│   └── FireEvent.ets               # 火情事件数据模型
└── pages/
    ├── EventList.ets               # 首页：能力展示区、统计、事件列表、刷新
    ├── EventDetail.ets             # 事件详情 + 状态切换 + 投屏/流转
    ├── DeviceCollaboration.ets     # 协同设备 + 位置共享
    ├── CommandCenter.ets           # 指挥中心大屏（三栏）
    ├── ManageUsers.ets             # 管理用户（发放账号）
    ├── AddEvent.ets / AccountLogin.ets / Login.ets  # 新增事件与登录
    └── ...
server/                             # 本机 MySQL 后端（可选）
├── index.js                        # Express API：events / users / risk 等
├── init.sql / add_users_role_column.sql
└── README.md
```

---

## 权限与配置

- **已配置**：`ohos.permission.INTERNET`（请求本机后端）、`ohos.permission.DISTRIBUTED_DATASYNC`（分布式数据同步）。
- **可选**：设备发现可申请 `ohos.permission.GET_DISTRIBUTED_DEVICE_INFO`（见 `module.json5`）。

---

## 作品提交说明

本仓库为参赛**代码**部分；完整提交包含：

- **设计文档**：见 `docs/`。
- **代码**：本仓库。
- **演示视频、用户手册**：用户手册见 [docs/用户手册.md](docs/用户手册.md)；演示视频请按赛方要求另行准备并提交。

---

## 相关文档

- [用户手册](docs/用户手册.md)
- [后端服务说明](server/README.md)
