import fs from 'node:fs/promises';

const output = process.argv[2];
const port = process.argv[3] ?? '9225';
const x = Number(process.argv[4] ?? '195');
const y = Number(process.argv[5] ?? '420');
const deltaY = Number(process.argv[6] ?? '-1200');
const repeats = Number(process.argv[7] ?? '4');
const scale = Number(process.argv[8] ?? '3');

if (!output) {
  console.error(
    'usage: node tool/cdp_scroll_shot.mjs <output.png> [port] [x] [y] [deltaY] [repeats] [scale]',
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

for (let index = 0; index < repeats; index++) {
  await send('Input.dispatchMouseEvent', {
    type: 'mouseWheel',
    x,
    y,
    deltaX: 0,
    deltaY,
  });
  await wait(350);
}
await wait(1200);

const screenshot = await send('Page.captureScreenshot', {
  format: 'png',
  captureBeyondViewport: false,
});
await fs.writeFile(output, Buffer.from(screenshot.data, 'base64'));
ws.close();
console.log(`wrote ${output}`);
