# SoloTowerDefense (Godot 4 GDScript)

基于 **Godot 4.8 (GDScript 2.0)** 重构的 2D 塔防游戏项目。原 Cocos Creator 与旧版 Web 原型已归档记录于 [FEATURES.md](./FEATURES.md) 并从代码库移除。

## 文档导航

- [01 · 迁移计划与开发记录](./docs/01-迁移计划与开发记录.md)
- [02 · 架构与开发规范](./docs/02-架构与开发规范.md)
- [03 · 数值与玩法系统说明](./docs/03-数值与玩法系统说明.md)
- [04 · 美术资源与音效规范](./docs/04-美术资源与音效规范.md)
- [05 · 部署与发布指南](./docs/05-部署与发布指南.md)
- [完整功能基线清单](./FEATURES.md)

## 运行方式

### 方式一：一键启动脚本（推荐）
- 双击根目录下的 [start.bat](./start.bat)，或在 PowerShell 中运行 `.\start.ps1`（会自动查找本机已安装的 Godot 并启动项目）。

### 方式二：Godot 编辑器手动导入
1. 安装 **Godot Engine 4.8**。
2. 打开 Godot Project Manager，点击 **Import（导入）**，选择本仓库根目录下的 [project.godot](./project.godot)。
3. 点击右上角 **运行项目 (F5)** 即可从 `HomeScene` 开始游玩。
