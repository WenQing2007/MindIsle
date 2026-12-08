# MindIsle 心屿 · 桌面版（Electron）

将原本「浏览器网页 + 命令行」的 Web 应用封装成 **Windows 桌面软件**：
用户只要双击安装包，即可得到原生桌面窗口程序，无需手动安装 Python / Node。

## 原理

```
Electron 壳（desktop/main.js）
   │  spawn 启动内置 FastAPI 后端
   ▼
后端 backend.exe（PyInstaller 打包）─────────────┬─ SQLite（%APPDATA%\MindIsle\data）
   │  监听 127.0.0.1:8321，且直接托管前端 dist        ├─ PDF 报告（…\data\output）
   ▼                                              └─ 语音缓存（…\data\audio\tts_cache）
桌面窗口 BrowserWindow.loadURL(http://127.0.0.1:8321)
```

- 后端 `backend/app.py` 本身已支持**托管前端静态文件**（`dist/`），因此桌面版不引入跨域/代理，
  窗口直接加载本地后端地址即可，`/api` 相对路径同源直达。
- 打包后的可写数据（数据库、报告、语音）通过 `MINDISLE_DATA_DIR` 环境变量落到
  `%APPDATA%\MindIsle\data\`，避免 PyInstaller 临时只读目录导致数据丢失。

## 目录结构

```
desktop/
├─ main.js                  # Electron 主进程（启动后端 + 开窗 + 退出清理）
├─ package.json             # Electron / electron-builder 配置
├─ build_app.ps1            # 一键打包（后端 exe + 安装包）
├─ backend/                 # 后端打包
│  ├─ backend.spec          #   PyInstaller 配置
│  └─ build_backend.ps1     #   单独打包后端脚本
├─ dist/                    # （构建产物）前端，复制自 Mindlsle_fronted/frontend/dist
├─ release/                 # （构建产物）Windows 安装包 / 便携版
└─ README.md
```

> 项目根新增 `run_server.py`：PyInstaller 打包入口，负责 import 真正的 FastAPI `app` 并交给 uvicorn。

## 构建步骤（在已装 Python 3.10+ 与 Node 18+ 的机器上）

PowerShell 一键执行：

```powershell
cd desktop
.\build_app.ps1
```

该脚本依次：
1. `python -m pip install --upgrade pyinstaller`
2. `python -m PyInstaller backend/backend.spec`  → 生成 `desktop/backend/dist/backend/backend.exe`
3. `npm install`（首次，会下载 Electron 运行时，约 100MB）
4. `npm run dist`（electron-builder）→ 产出 `desktop/release/` 下的 NSIS 安装包

安装后桌面会生成「MindIsle心屿」快捷方式，双击即用。

## 开发调试（不打包，直接跑桌面壳）

```powershell
cd desktop
npm install
npm start        # 主进程会用系统 python 在项目根起 uvicorn，再打开窗口
```

也可先单独验证后端能起来：

```powershell
python -m uvicorn backend.app:app --port 8321   # 浏览器打开 http://127.0.0.1:8321
```

## 说明与注意

- 依赖 LLM 的联网能力：`.env` 中的 `LLM_API_KEY` / `LLM_API_BASE` 在桌面版同样生效
  （后端启动时仍会读取项目根 `.env`）。未配置时自动降级为内置模板兜底，功能不受影响。
- 语音 STT/TTS 依赖 `faster-whisper`、`edge-tts`、`piper-tts` 等较重库；
  若打包时不含这些（精简后端），对应语音按钮会自动降级/报可读错误，其余功能不受影响。
- PDF 中文字体优先使用系统 `simhei.ttf`，缺失时自动回退 `msyh.ttc` / `simsun.ttc`。
