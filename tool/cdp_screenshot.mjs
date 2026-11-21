import fs from 'node:fs/promises';

const url = process.argv[2];
const output = process.argv[3];
const port = process.argv[4] ?? '9223';
const width = Number(process.argv[5] ?? '390');
const height = Number(process.argv[6] ?? '844');
const scale = Number(process.argv[7] ?? '1');

if (!url || !output) {
  console.error(
    'usage: node tool/cdp_screenshot.mjs <url> <output.png> [port] [width] [height] [scale]',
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

await send('Page.enable');
await send('Emulation.setDeviceMetricsOverride', {
  width,
  height,
  deviceScaleFactor: scale,
  mobile: true,
});
await send('Page.navigate', { url });
await new Promise((resolve) => setTimeout(resolve, 8000));

const screenshot = await send('Page.captureScreenshot', {
  format: 'png',
  captureBeyondViewport: false,
});
await fs.writeFile(output, Buffer.from(screenshot.data, 'base64'));
ws.close();
console.log(`wrote ${output}`);
