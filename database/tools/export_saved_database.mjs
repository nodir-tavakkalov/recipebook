import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { createWriteStream } from 'node:fs';
import { open, readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { join } from 'node:path';
import { pipeline } from 'node:stream/promises';
import { setTimeout as delay } from 'node:timers/promises';

const [portArgument, profile, script, web, snapshot] = process.argv.slice(2);
const port = Number(portArgument);
const host = 'localhost:' + port;
const origin = 'http://' + host;
const files = new Map([
  ['/export.js', [script, 'application/javascript']],
  ['/sqlite3.wasm', [join(web, 'sqlite3.wasm'), 'application/wasm']],
  ['/sqflite_sw.js', [join(web, 'sqflite_sw.js'), 'application/javascript']],
]);
const page = `<!doctype html><meta charset="utf-8">
<script>
window.saveRecipeBookSnapshot = (body) => fetch('/snapshot', {method:'POST', body});
window.reportRecipeBookExportError = (body) => fetch('/failure', {method:'POST', body});
</script>
<script defer src="/export.js"></script>`;

const { promise: exported, resolve: done, reject: fail } = Promise.withResolvers();
const server = createServer(async (request, response) => {
  if (request.headers.host !== host) {
    response.writeHead(403).end();
    return;
  }
  const path = new URL(request.url, origin).pathname;
  try {
    if (request.method === 'GET' && path === '/') {
      response.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' }).end(page);
    } else if (request.method === 'GET' && files.has(path)) {
      const [file, type] = files.get(path);
      const body = await readFile(file);
      response.writeHead(200, { 'Content-Type': type }).end(body);
    } else if (request.method === 'POST' && request.headers.origin === origin && path === '/snapshot') {
      await pipeline(request, createWriteStream(snapshot, { flags: 'wx' }));
      const file = await open(snapshot, 'r');
      try {
        const header = Buffer.alloc(16);
        await file.read(header, 0, header.length, 0);
        if (header.toString() !== 'SQLite format 3\0' || (await file.stat()).size < 512) {
          throw Error('Полученный файл не содержит корректного заголовка SQLite.');
        }
      } finally {
        await file.close();
      }
      response.writeHead(204).end();
      done();
    } else if (request.method === 'POST' && request.headers.origin === origin && path === '/failure') {
      let message = '';
      for await (const chunk of request) {
        message += chunk;
        if (message.length > 1024) break;
      }
      response.writeHead(204).end();
      fail(Error(message.slice(0, 1024)));
    } else {
      response.writeHead(404).end();
    }
  } catch (error) {
    response.writeHead(500).end();
    fail(error);
  }
});
server.listen(port, '127.0.0.1');
await once(server, 'listening');

const browserPath = join(process.env['ProgramFiles(x86)'] ?? 'C:/Program Files (x86)', 'Microsoft/Edge/Application/msedge.exe');
const edge = spawn(browserPath, [
  '--headless=new', '--no-first-run', '--disable-background-networking',
  '--remote-debugging-port=0', '--user-data-dir=' + profile, origin + '/',
], { windowsHide: true, stdio: 'ignore' });
const exited = once(edge, 'exit');
let timeout;
try {
  await Promise.race([
    exported,
    exited.then(() => { throw Error('Edge закрылся до завершения экспорта.'); }),
    new Promise((_, reject) => {
      timeout = setTimeout(() => reject(Error('Edge не передал снимок за 45 секунд.')), 45000);
    }),
  ]);
} finally {
  clearTimeout(timeout);
  try {
    const [debugPort, endpoint] = (await readFile(join(profile, 'DevToolsActivePort'), 'utf8')).trim().split(/\r?\n/);
    const socket = new WebSocket('ws://127.0.0.1:' + debugPort + endpoint);
    socket.onopen = () => socket.send(JSON.stringify({ id: 1, method: 'Browser.close' }));
    await Promise.race([exited, delay(2500)]);
    socket.close();
  } catch {
    // The isolated process might already have exited.
  }
  if (edge.exitCode === null) edge.kill();
  server.closeAllConnections();
  server.close();
}
