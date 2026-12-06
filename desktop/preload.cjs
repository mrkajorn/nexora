// Minimal secure preload bridge for NEXORA Standalone Desktop
const { contextBridge } = require('electron');

contextBridge.exposeInMainWorld('nexoraDesktop', {
  isStandaloneApp: true,
  platform: process.platform,
});
