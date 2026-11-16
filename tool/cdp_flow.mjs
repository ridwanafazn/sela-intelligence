import fs from 'node:fs/promises';
import path from 'node:path';

const baseUrl = process.argv[2] ?? 'http://127.0.0.1:8095';
const journalId = process.argv[3];
const outputDir = process.argv[4] ?? 'build/screens';
const port = process.argv[5] ?? '9223';

await fs.mkdir(outputDir, { recursive: true });

const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
const target = targets.find((item) => item.type === 'page');
if (!target) {
  throw new Error('No Chrome page target found');
}

const ws = new WebSocket(target.webSocketDebuggerUrl);
const pending = new Map();
let nextId = 0;

ws.addEventListener('message', (event) => {
  const message = JSON.parse(event.data);
  if (message.id && pending.has(message.id)) {
    const resolve = pending.get(message.id);
    pending.delete(message.id);
    resolve(message);
  }
});

await new Promise((resolve, reject) => {
  ws.addEventListener('open', resolve, { once: true });
  ws.addEventListener('error', reject, { once: true });
});

function send(method, params = {}) {
  return new Promise((resolve, reject) => {
    const id = ++nextId;
    pending.set(id, (message) => {
      if (message.error) {
        reject(new Error(`${method}: ${JSON.stringify(message.error)}`));
      } else {
        resolve(message.result);
      }
    });
    ws.send(JSON.stringify({ id, method, params }));
  });
}

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function navigate(hash, delay = 4000) {
  await send('Page.navigate', { url: `${baseUrl}/#${hash}` });
  await wait(delay);
}

async function shot(name) {
  const screenshot = await send('Page.captureScreenshot', {
    format: 'png',
    captureBeyondViewport: false,
  });
  const file = path.join(outputDir, name);
  await fs.writeFile(file, Buffer.from(screenshot.data, 'base64'));
  console.log(`wrote ${file}`);
}

async function click(x, y) {
  await send('Input.dispatchMouseEvent', {
    type: 'mousePressed',
    x,
    y,
    button: 'left',
    clickCount: 1,
  });
  await send('Input.dispatchMouseEvent', {
    type: 'mouseReleased',
    x,
    y,
    button: 'left',
    clickCount: 1,
  });
  await wait(300);
}

async function type(text) {
  await send('Input.insertText', { text });
  await wait(300);
}

await send('Page.enable');
await send('Emulation.setDeviceMetricsOverride', {
  width: 390,
  height: 844,
  deviceScaleFactor: 1,
  mobile: true,
});

await navigate('/login', 12000);
await shot('flow_01_login.png');

await click(195, 307);
await type('preview@sela.local');
await click(195, 367);
await type('Preview!2026');
await click(195, 435);
await wait(5000);
await shot('flow_02_journal_list.png');

if (journalId) {
  await navigate(`/journal/${journalId}`, 4000);
  await shot('flow_03_journal_detail.png');
}

await navigate('/journal/new', 3000);
await click(195, 300);
await type(
  'Malam ini saya ingin menulis satu hal yang saya syukuri: waktu tenang setelah hari yang sibuk.',
);
await wait(3200);
await shot('flow_04_journal_autosave.png');

await navigate('/companion', 4000);
await shot('flow_05_companion.png');

await navigate('/profile', 3000);
await shot('flow_06_profile.png');

ws.close();
