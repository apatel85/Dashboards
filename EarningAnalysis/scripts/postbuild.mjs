/**
 * Runs after `vite build`:
 *  1. puts the shared PIN gate back into dist/index.html (the build source has none)
 *  2. restores index.html to the redirect page that sends visitors to ./dist/
 */
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const APP = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GATE = '<script src="/Dashboards/gate.js"></script>';

const dist = path.join(APP, 'dist', 'index.html');
let html = fs.readFileSync(dist, 'utf8');
if (!html.includes('/Dashboards/gate.js')) {
  html = html.replace(/<head>\r?\n?/, (m) => `${m.trimEnd()}\n${GATE}\n`);
  if (!html.includes(GATE)) throw new Error('postbuild: no <head> in dist/index.html, gate not added');
  fs.writeFileSync(dist, html);
}
fs.copyFileSync(path.join(APP, 'redirect-stub.html'), path.join(APP, 'index.html'));
console.log('postbuild: gate present, redirect page restored');
