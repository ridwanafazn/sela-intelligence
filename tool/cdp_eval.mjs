const script = process.argv[2];
const port = process.argv[3] ?? '9223';

if (!script) {
  console.error('usage: node tool/cdp_eval.mjs <script> [port]');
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

const result = await send('Runtime.evaluate', {
  expression: script,
  returnByValue: true,
  awaitPromise: true,
});
console.log(JSON.stringify(result.result.value, null, 2));
ws.close();
