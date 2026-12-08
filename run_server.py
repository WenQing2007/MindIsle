"""MindIsle 桌面版后端入口（PyInstaller 打包使用）。

直接导入 FastAPI 实例并交给 uvicorn 启动，这样 PyInstaller 静态分析能
完整收集 backend / ai_agents 的代码依赖树。

所有可写数据目录（SQLite、PDF 报告、语音缓存）均由 Electron 启动后端时
注入的 MINDISLE_DATA_DIR 等环境变量定位到用户可写目录，保证打包后数据可持久化。
"""
import os
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ROOT, "backend"))
sys.path.insert(0, ROOT)

from app import app  # noqa: E402  (backend/app.py)

import uvicorn  # noqa: E402

if __name__ == "__main__":
    uvicorn.run(
        app,
        host=os.environ.get("MINDISLE_HOST", "127.0.0.1"),
        port=int(os.environ.get("MINDISLE_PORT", "8321")),
        log_level=os.environ.get("MINDISLE_LOG_LEVEL", "warning"),
    )
