const { app, BrowserWindow, shell, Menu } = require('electron');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

let mainWindow = null;
let embeddedServer = null;

async function bootEmbeddedRelay() {
  const serverModulePath = path.join(__dirname, 'app', 'tool', 'kairo_server.mjs');
  process.env.NEXORA_EMBEDDED = '1';
  process.env.PORT = '0'; // Dynamic free loopback port — zero conflicts!
  const mod = await import(pathToFileURL(serverModulePath).href);
  if (typeof mod.startNexoraServer === 'function') {
    const info = await mod.startNexoraServer({
      port: 0,
      webRoot: path.join(__dirname, 'app', 'build', 'web'),
      dataDir: path.join(__dirname, 'app', 'tool'),
    });
    embeddedServer = info.server;
    return info.port;
  }
  throw new Error('Embedded NEXORA relay did not export startNexoraServer');
}

async function createWindow(port) {
  mainWindow = new BrowserWindow({
    width: 1380,
    height: 880,
    minWidth: 960,
    minHeight: 640,
    title: 'NEXORA — AI Market Intelligence',
    backgroundColor: '#060D0B',
    titleBarStyle: process.platform === 'darwin' ? 'hiddenInset' : 'default',
    trafficLightPosition: process.platform === 'darwin' ? { x: 14, y: 14 } : undefined,
    show: false,
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true,
      preload: path.join(__dirname, 'preload.cjs'),
    },
  });

  // Open external URLs (e.g., GitHub Release downloads) in OS default browser
  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    if (url.startsWith('http://127.0.0.1:') || url.startsWith('http://localhost:')) {
      return { action: 'allow' };
    }
    shell.openExternal(url);
    return { action: 'deny' };
  });

  mainWindow.once('ready-to-show', () => {
    mainWindow.show();
  });

  mainWindow.on('closed', () => {
    mainWindow = null;
  });

  await mainWindow.loadURL(`http://127.0.0.1:${port}/`);
}

function buildAppMenu() {
  const isMac = process.platform === 'darwin';
  const template = [
    ...(isMac
      ? [
          {
            label: 'NEXORA',
            submenu: [
              { role: 'about', label: 'About NEXORA' },
              { type: 'separator' },
              { role: 'hide' },
              { role: 'hideOthers' },
              { role: 'unhide' },
              { type: 'separator' },
              { role: 'quit', label: 'Quit NEXORA' },
            ],
          },
        ]
      : []),
    {
      label: 'Edit',
      submenu: [
        { role: 'undo' },
        { role: 'redo' },
        { type: 'separator' },
        { role: 'cut' },
        { role: 'copy' },
        { role: 'paste' },
        { role: 'selectAll' },
      ],
    },
    {
      label: 'View',
      submenu: [
        { role: 'reload' },
        { role: 'forceReload' },
        { type: 'separator' },
        { role: 'resetZoom' },
        { role: 'zoomIn' },
        { role: 'zoomOut' },
        { type: 'separator' },
        { role: 'togglefullscreen' },
      ],
    },
    {
      label: 'Window',
      submenu: [{ role: 'minimize' }, { role: 'close' }],
    },
  ];
  Menu.setApplicationMenu(Menu.buildFromTemplate(template));
}

app.whenReady().then(async () => {
  buildAppMenu();
  try {
    const port = await bootEmbeddedRelay();
    await createWindow(port);
  } catch (err) {
    console.error('Failed to launch NEXORA standalone app:', err);
    app.quit();
  }

  app.on('activate', async () => {
    if (BrowserWindow.getAllWindows().length === 0 && embeddedServer) {
      const addr = embeddedServer.address();
      if (addr && typeof addr === 'object') {
        await createWindow(addr.port);
      }
    }
  });
});

app.on('window-all-closed', () => {
  if (embeddedServer) {
    try {
      embeddedServer.close();
    } catch (_) {}
  }
  app.quit();
});
