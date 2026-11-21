import fs from 'node:fs/promises';
import path from 'node:path';

const baseUrl = process.argv[2] ?? 'http://127.0.0.1:8096';
const outputDir = process.argv[3] ?? 'build/screens';
const port = process.argv[4] ?? '9223';
const email = `phase2-${Date.now()}@sela.local`;
const password = 'Phase2!2026';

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

async function navigate(hash, delay = 3500) {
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
  await wait(250);
}

async function type(text) {
  await send('Input.insertText', { text });
  await wait(250);
}

async function wheel(deltaY) {
  await send('Input.dispatchMouseEvent', {
    type: 'mouseWheel',
    x: 200,
    y: 600,
    deltaX: 0,
    deltaY,
  });
  await wait(500);
}

await send('Page.enable');
await send('Emulation.setDeviceMetricsOverride', {
  width: 390,
  height: 844,
  deviceScaleFactor: 1,
  mobile: true,
});

await navigate('/register', 5000);
await click(195, 291);
await type('Ridwan Phase 2');
await click(195, 357);
await type(email);
await click(195, 423);
await type(password);
await click(195, 489);
await type(password);
await click(195, 556);
await wait(7000);
await shot('phase2_01_journal.png');

await navigate('/insights', 4000);
await shot('phase2_02_insights.png');

await navigate('/profile', 3500);
await shot('phase2_03_profile.png');
await wheel(620);
await shot('phase2_04_profile_scrolled.png');

await navigate('/memories', 3500);
await shot('phase2_05_memories.png');

await navigate('/privacy-center', 3500);
await shot('phase2_06_privacy.png');

await navigate('/search', 3000);
await shot('phase2_07_search.png');

await navigate('/insights/schedule', 3500);
await shot('phase2_08_schedule.png');

await navigate('/sessions', 3500);
await shot('phase2_09_sessions.png');

await navigate('/forgot-password', 3000);
await shot('phase2_10_forgot_password.png');

console.log(`registered ${email}`);
ws.close();
