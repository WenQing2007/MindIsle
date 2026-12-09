# -*- mode: python ; coding: utf-8 -*-
# MindIsle 桌面版后端打包配置（PyInstaller, onedir 模式）
#
# 构建命令：
#   python -m PyInstaller --noconfirm --clean desktop/backend/backend.spec
# 产物： dist/backend/backend.exe（连同其同目录依赖，供 Electron 作为资源携带）

import os

from PyInstaller.utils.hooks import collect_all

# 项目根目录（spec 文件位于 desktop/backend/ 下，向上两级即项目根）
# 用 PyInstaller 内置的 SPECPATH 定位，比 os.getcwd() 可靠——
# 因为 build_backend.ps1 会先 cd 到本目录再运行 PyInstaller，cwd 不一定是项目根。
PROJECT_ROOT = os.path.abspath(os.path.join(SPECPATH, "..", ".."))
BACKEND_DIR = os.path.join(PROJECT_ROOT, "backend")

# 收集 Web 框架相关包的运行时数据（模板/元数据等）
datas, binaries, hiddenimports = [], [], []
for _pkg in ("fastapi", "starlette", "uvicorn", "pydantic", "anyio", "fpdf2"):
    _d, _b, _h = collect_all(_pkg)
    datas += _d
    binaries += _b
    hiddenimports += _h

# uvicorn 部分子模块是按需动态加载的，必须显式声明
hiddenimports += [
    "uvicorn.logging",
    "uvicorn.loops",
    "uvicorn.loops.auto",
    "uvicorn.protocols",
    "uvicorn.protocols.http",
    "uvicorn.protocols.http.auto",
    "uvicorn.protocols.websockets",
    "uvicorn.protocols.websockets.auto",
    "uvicorn.lifespan",
    "uvicorn.lifespan.on",
    "httptools",
    "websockets",
]

# 把已构建的前端 dist 一并打进后端运行时数据目录，
# 使打包后的后端能直接托管前端页面（供桌面版窗口加载）。
_FRONTEND_DIST = os.path.join(PROJECT_ROOT, "Mindlsle_fronted", "frontend", "dist")
if os.path.isdir(_FRONTEND_DIST):
    datas.append((_FRONTEND_DIST, "frontend_dist"))


# 排除一切后端运行无关的重量级包（Anaconda 环境里默认装了很多）
# —— 既避免 Qt 多绑定冲突中止，也显著加快打包。后端实际不需要这些库。
excludes = [
    "PyQt6", "PyQt5", "PySide6", "PySide2", "PyQt6.QtCore", "PyQt6.QtGui",
    "PyQt6.QtWidgets", "PyQt6.QtOpenGL", "PyQt6.QtOpenGLWidgets",
    "PySide6.QtCore", "PySide6.QtGui", "PySide6.QtWidgets",
    "matplotlib", "pandas", "scipy", "numpy", "sympy",
    "torch", "tensorflow", "caffe", "keras", "sklearn", "scikit-learn",
    "pyqtgraph", "vispy", "plotly", "bokeh", "gensim",
    "botocore", "boto3", "s3transfer", "awscli", "requests_aws4auth",
    "zmq", "pyarrow", "llvmlite", "numexpr",
    "lxml", "tables", "openpyxl", "xlsxwriter", "xlrd", "odf",
    "sqlalchemy", "sphinx", "pytest", "IPython", "jupyter",
    "notebook", "nbclient", "jupyter_client", "prompt_toolkit",
    "flask", "django", "werkzeug", "jinja2",
    "tkinter", "_tkinter", "Tkinter",
]

a = Analysis(
    [os.path.join(PROJECT_ROOT, "run_server.py")],
    pathex=[PROJECT_ROOT, BACKEND_DIR],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=excludes,
    noarchive=False,
)

pyz = PYZ(a.pure)

_ICON_PATH = os.path.join(PROJECT_ROOT, "desktop", "build", "icon.ico")

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name="backend",
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=False,
    console=True,  # 保留控制台日志便于排查；正式版可改 False 并配日志文件
    icon=_ICON_PATH if os.path.isfile(_ICON_PATH) else None,
    disable_windowed_traceback=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)

coll = COLLECT(
    exe,
    a.binaries,
    a.datas,
    strip=False,
    upx=False,
    upx_exclude=[],
    name="backend",
)