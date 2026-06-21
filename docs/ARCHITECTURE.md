# 项目架构

## 总体结构

本仓库采用多应用单仓库结构，包含一个原生 macOS 客户端和一个 Streamlit 客户端。

两套实现可以独立运行和打包，共享产品目标，但不直接共享源码，以避免 Swift 与 Python 构建系统相互耦合。

## 原生 macOS 应用

源码位于 `Sources/Fond/`，遵循 Swift Package Manager 的标准目录约定。

### App

应用生命周期和程序入口，只负责组装根视图与全局依赖。

### Models

基金、持仓、投资记录等领域数据结构。模型层不依赖界面层。

### Services

负责访问外部基金、净值和行情接口，以及判断交易时段。

### Stores

负责应用状态、业务流程编排和本地持久化。View 通过 Store 获取和修改状态，不直接读写 JSON 文件。

### Support

无业务状态的通用代码，例如格式化、HTML 解析和设计系统。

### Views

SwiftUI 页面与可复用组件。View 层不直接执行网络请求和文件操作。

## Streamlit 应用

源码位于 `apps/streamlit/`。

### app.py

页面入口、Streamlit 会话状态和界面组合。

### fond_web/core

纯计算逻辑。该层不依赖 Streamlit、网络和文件系统，便于单元测试。

### fond_web/services

外部数据接口和交易时段服务。服务层不负责界面状态。

### fond_web/repositories

本地 JSON 数据读写和数据目录解析。业务代码不应直接拼接本地文件路径。

### fond_web/ui

界面样式和仅与 Streamlit 展示有关的辅助内容。

## 依赖方向

推荐依赖方向：

```text
UI / Views
    ↓
Stores / application state
    ↓
Services + Repositories
    ↓
Models / Core
```

底层模块不反向依赖界面模块。

## 目录约定

- `assets/`：正式应用资源，可参与构建和发布。
- `docs/assets/`：设计稿、参考图等文档资源，不参与应用构建。
- `scripts/`：开发、构建和打包入口。
- `deploy/`：Apache、Nginx 等部署配置。
- `build/`、`dist/`、`.build/`：可重新生成的产物，必须保持在 Git 忽略列表中。

## 本地数据原则

用户产生的数据存放在操作系统的应用数据目录，不存放在源码根目录，也不提交到 Git。

使用 `FOND_DATA_DIR` 可以在测试、部署或打包环境中覆盖默认位置。
