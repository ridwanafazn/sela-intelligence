import fs from 'node:fs/promises';
import path from 'node:path';

const x = Number(process.argv[2]);
const y = Number(process.argv[3]);
const text = process.argv[4];
const output = process.argv[5];
const port = process.argv[6] ?? '9223';
const waitMs = Number(process.argv[7] ?? '3500');
const scale = Number(process.argv[8] ?? '1');

if (!Number.isFinite(x) || !Number.isFinite(y) || !text || !output) {
  console.error(
    'usage: node tool/cdp_type_shot.mjs <x> <y> <text> <output.png> [port] [waitMs] [scale]',
  );
  process.exit(1);
}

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

await send('Page.enable');
await send('Emulation.setDeviceMetricsOverride', {
  width: 390,
  height: 844,
  deviceScaleFactor: scale,
  mobile: true,
});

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
await send('Input.insertText', { text });
await wait(waitMs);

const screenshot = await send('Page.captureScreenshot', {
  format: 'png',
  captureBeyondViewport: false,
});
await fs.mkdir(path.dirname(output), { recursive: true });
await fs.writeFile(output, Buffer.from(screenshot.data, 'base64'));
console.log(`wrote ${output}`);
ws.close();
