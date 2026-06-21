# 基金助手（Fond）

基金助手是一个基金持仓、实时行情和收益估算工具。仓库同时维护两套客户端：

- **原生 macOS 应用**：SwiftUI + Swift Package Manager，作为主要桌面客户端。
- **Streamlit 应用**：Python + Streamlit，适合快速调试、网页部署和功能验证。

> 页面和应用展示的估算结果仅供个人参考，不构成投资建议。第三方行情接口可能存在延迟、限流或结构变更。

## 主要功能

- 查询基金名称、重仓股票和最新净值
- 根据股票实时行情估算基金当日涨跌
- 计算今日估算收益与最新实际收益
- 管理关注基金和持仓金额
- 按 A 股交易时段控制自动刷新
- 展示实时估值趋势

## 环境要求

### 原生 macOS 应用

- macOS 14 或更高版本
- Apple Silicon Mac
- Swift 5.9 或更高版本
- Xcode Command Line Tools

### Streamlit 应用

- Python 3.10 或更高版本

## 快速开始

### 运行原生 macOS 应用

```bash
./scripts/build_and_run.sh
```

调试和日志模式：

```bash
./scripts/build_and_run.sh --debug
./scripts/build_and_run.sh --logs
./scripts/build_and_run.sh --verify
```

### 打包原生 macOS 应用

```bash
./scripts/package_native_macos_app.sh
```

生成结果位于 `build/`。

### 运行 Streamlit 应用

建议创建独立虚拟环境：

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r apps/streamlit/requirements.txt
./scripts/run_streamlit.sh
```

也可以直接从子目录启动：

```bash
cd apps/streamlit
python -m streamlit run app.py
```

默认访问地址：

```text
http://localhost:8501
```

### 打包 Streamlit macOS 应用

```bash
./scripts/package_streamlit_macos_app.sh
```

该脚本会创建独立 Python 虚拟环境并生成 `.app` 和 `.dmg`，结果位于 `build/streamlit/`。

## 项目结构

```text
.
├── Package.swift                 # Swift Package Manager 配置
├── Sources/Fond/                 # 原生 SwiftUI 应用源码
│   ├── App/                      # 应用入口
│   ├── Models/                   # 领域模型
│   ├── Services/                 # 行情和市场服务
│   ├── Stores/                   # 状态与本地持久化
│   ├── Support/                  # 设计系统和通用工具
│   └── Views/                    # SwiftUI 页面与组件
├── apps/streamlit/               # Streamlit 子应用
│   ├── app.py                    # Streamlit 入口
│   ├── fond_web/
│   │   ├── core/                 # 纯计算逻辑
│   │   ├── repositories/         # JSON 持久化
│   │   ├── services/             # 外部数据与市场服务
│   │   └── ui/                   # 界面样式与辅助代码
│   ├── tests/                    # Python 基础测试
│   ├── pyproject.toml            # Python 项目元数据
│   └── requirements.txt          # 打包和部署依赖
├── assets/                       # 正式应用资源
├── deploy/                       # Web 服务器部署配置
├── docs/                         # 架构文档和设计参考资料
├── scripts/                      # 构建、运行和打包脚本
└── build/                        # 构建产物，不提交到 Git
```

更详细的分层说明见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

## 本地数据

应用数据不保存在源码目录中。

默认位置：

- macOS：`~/Library/Application Support/Fond/`
- Windows：`%APPDATA%/Fond/`
- Linux：`$XDG_DATA_HOME/fond/`，未设置时为 `~/.local/share/fond/`

可以使用环境变量覆盖：

```bash
export FOND_DATA_DIR=/path/to/fond-data
```

主要数据文件：

- `invest_cache.json`：持仓金额和净值日期
- `favorite_funds.json`：关注基金
- `fund_codes_cache.json`：基金代码缓存
- `watchlist_cache.json`：旧版关注列表兼容数据

## 测试与检查

运行 Python 基础测试：

```bash
python -m unittest discover -s apps/streamlit/tests -v
```

检查 Python 语法：

```bash
python -m compileall -q apps/streamlit
```

检查 Shell 脚本：

```bash
bash -n scripts/*.sh
```

构建 Swift 应用：

```bash
swift build
```

## Web 部署

Apache 相关文件位于 `deploy/apache/`。

部署 Streamlit 时需要确保反向代理支持 WebSocket。Nginx 常用配置：

```nginx
proxy_http_version 1.1;
proxy_set_header Upgrade $http_upgrade;
proxy_set_header Connection "upgrade";
proxy_set_header Host $host;
```
