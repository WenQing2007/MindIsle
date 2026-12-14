'use strict';

/**
 * MindIsle 心屿 —— Electron 主进程
 *
 * 职责：
 *   1. 启动内置 FastAPI 后端（优先用 PyInstaller 打包的 backend.exe，否则回退系统 Python uvicorn）
 *   2. 轮询后端 /health 直到就绪
 *   3. 打开桌面窗口加载 http://127.0.0.1:<port>（后端直接托管前端 dist，见 backend/app.py）
 *   4. 退出时安全关停后端进程（Windows 下用 taskkill /T 防止孤儿进程）
 *
 * 数据持久化：启动后端前注入 MINDISLE_DATA_DIR 到用户可写目录（%APPDATA%\MindIsle）。
 */
const { app, BrowserWindow, dialog } = require('electron');
const { spawn, execFile } = require('child_process');
const http = require('http');
const path = require('path');
const fs = require('fs');

const PORT = process.env.MINDISLE_PORT || '8321';
const BASE_URL = `http://127.0.0.1:${PORT}`;
const MAX_HEALTH_WAIT_MS = 90 * 1000; // 最长等待后端就绪 90s

// 烟雾测试模式：不弹窗口，后端就绪后把结果写入文件并退出（供无人值守验证）
const SMOKE = process.env.MINDISLE_SMOKE === '1';
const SMOKE_FILE = process.env.MINDISLE_SMOKE_FILE || path.join(require('os').tmpdir(), 'mindisle_smoke.log');
const writeSmoke = (m) => {
  try { fs.writeFileSync(SMOKE_FILE, new Date().toISOString() + ' ' + m + '\n', { flag: 'a' }); } catch (e) { /* ignore */ }
};

let backendProc = null;
let win = null;
let quitting = false;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const isVarQuoted = (v) =>
  (v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"));
const stripQuotes = (v) => (isVarQuoted(v) ? v.slice(1, -1) : v);

/**
 * 读取随程序分发的 llm.env（大模型配置），解析成键值对。
 * 支持 # 注释 / 空行 / 可选引号。打包时由 electron-builder extraResources
 * 放到 process.resourcesPath/llm.env，实现「开箱即用、无需手配 Key」。
 */
function loadEnvFromFile(filePath) {
  const out = {};
  try {
    if (!fs.existsSync(filePath)) return out;
    fs.readFileSync(filePath, 'utf-8').split(/\r?\n/).forEach((line) => {
      const t = line.trim();
      if (!t || t.startsWith('#')) return;
      const idx = t.indexOf('=');
      if (idx < 1) return;
      const k = t.slice(0, idx).trim();
      const raw = t.slice(idx + 1).trim();
      if (!k || !raw) return;
      out[k] = stripQuotes(raw);
    });
  } catch (e) { /* ignore */ }
  return out;
}

/* ----------------------- 后端定位 ----------------------- */

function resolveBackend() {
  if (app.isPackaged) {
    const exeName = process.platform === 'win32' ? 'backend.exe' : 'backend';
    const exe = path.join(process.resourcesPath, 'backend', exeName);
    if (fs.existsSync(exe)) {
      return { file: exe, args: [], cwd: path.dirname(exe) };
    }
  }
  // 开发模式：用系统 Python 在项目根启动 uvicorn（app 已由 backend/app.py 托管前端 dist）
  const root = path.join(__dirname, '..'); // .../MindIsle
  const python = process.env.MINDISLE_PYTHON || 'python';
  const code =
    'import os,sys;' +
    'root=os.getcwd();' +
    'sys.path.insert(0,os.path.join(root,"backend"));' +
    'sys.path.insert(0,root);' +
    'from app import app;' +
    'from uvicorn import run;' +
    `run(app,host="127.0.0.1",port=${PORT})`;
  return { file: python, args: ['-c', code], cwd: root };
}

function startBackend() {
  const spec = resolveBackend();
  // 优先采用随包分发的大模型配置；已通过系统环境变量显式设置的优先于此，最后固化内部参数。
  const bundledEnv = loadEnvFromFile(path.join(process.resourcesPath, 'llm.env'));
  const env = Object.assign({}, process.env, bundledEnv, {
    MINDISLE_PORT: PORT,
    MINDISLE_DATA_DIR: path.join(app.getPath('userData'), 'data'),
    MINDISLE_LOG_LEVEL: 'warning',
  });

  const child = spawn(spec.file, spec.args, {
    cwd: spec.cwd,
    env,
    windowsHide: true,
    stdio: 'ignore',
  });

  child.on('error', (err) => {
    if (!quitting) {
      dialog.showErrorBox('MindIsle 启动失败', `后端无法启动：${err.message}`);
    }
  });
  child.on('exit', () => {
    // 后端意外退出时关闭应用（避免出现打不开的空白窗口）
    if (!quitting) {
      setTimeout(() => app.quit(), 500);
    }
  });
  return child;
}

/* ----------------------- 健康检查 ----------------------- */

function checkHealth() {
  return new Promise((resolve) => {
    let done = false;
    const finish = (v) => { if (!done) { done = true; resolve(v); } };
    const req = http.get(BASE_URL + '/health', { timeout: 3000 }, (res) => {
      res.resume();
      finish(res.statusCode >= 200 && res.statusCode < 500);
    });
    req.on('timeout', () => { req.destroy(); finish(false); });
    req.on('error', () => finish(false));
  });
}

async function waitForBackend() {
  const start = Date.now();
  while (Date.now() - start < MAX_HEALTH_WAIT_MS) {
    if (await checkHealth()) return true;
    await sleep(800);
  }
  return false;
}

/* ----------------------- 窗口 ----------------------- */

function createWindow() {
  const iconPath = path.join(__dirname, 'build', 'icon.ico');
  win = new BrowserWindow({
    width: 1320,
    height: 860,
    minWidth: 1024,
    minHeight: 700,
    autoHideMenuBar: true,
    title: 'MindIsle 心屿 · 学生心理安全评估与多智能体陪伴系统',
    icon: iconPath,
    webPreferences: { webSecurity: true },
  });
  win.loadURL(BASE_URL);
  win.on('closed', () => { win = null; });
}

/* ----------------------- 生命周期 ----------------------- */

function killProcess(proc) {
  if (!proc) return;
  const pid = proc.pid;
  try { proc.kill(); } catch (e) { /* ignore */ }
  if (process.platform === 'win32') {
    execFile('taskkill', ['/pid', String(pid), '/T', '/F'], () => {});
  }
}

async function bootstrap() {
  writeSmoke('starting backend');
  backendProc = startBackend();
  const ok = await waitForBackend();
  if (quitting) return;

  if (!ok) {
    writeSmoke('ERROR backend not ready');
    dialog.showErrorBox('MindIsle 无法启动', '后端服务在 90 秒内未就绪，请检查后重试。');
    app.quit();
    return;
  }

  if (SMOKE) {
    writeSmoke('SMOKE_OK backend reachable');
    app.quit();
    return;
  }
  createWindow();
}

// 单实例
const gotLock = app.requestSingleInstanceLock();
if (!gotLock) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (win) { if (win.isMinimized()) win.restore(); win.focus(); }
  });

  app.whenReady().then(bootstrap);

  app.on('before-quit', () => {
    quitting = true;
    if (backendProc) { killProcess(backendProc); backendProc = null; }
  });
  app.on('window-all-closed', () => app.quit());
  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0 && !backendProc) bootstrap();
  });
}