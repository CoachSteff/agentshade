// node webcheck.mjs <out folder>: opens website/ in headless Chrome at 1440 and 390 px, light and dark, photographs #demo,
// checks for horizontal overflow and foreign requests, and plays the video for a second.
import { spawn } from 'node:child_process'; import fs from 'node:fs'; import path from 'node:path'
const site = path.resolve(import.meta.dirname, '../../website'), out = path.resolve(process.argv[2]), port = 8933, dbg = 9333
fs.mkdirSync(out, { recursive: true })
const srv = spawn('python3', ['-m', 'http.server', String(port), '--bind', '127.0.0.1', '-d', site], { stdio: 'ignore' })
const chrome = spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', ['--headless=new', `--remote-debugging-port=${dbg}`, `--user-data-dir=${out}/profile`, '--hide-scrollbars', 'about:blank'], { stdio: 'ignore' })
const sleep = ms => new Promise(r => setTimeout(r, ms))
let page; for (let i = 0; i < 60 && !page; i++) { await sleep(250); try { page = (await (await fetch(`http://127.0.0.1:${dbg}/json`)).json()).find(t => t.type === 'page') } catch {} }
const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r)
let id = 0; const wait = new Map(), foreign = new Set(), failed = new Set()
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id) { wait.get(d.id)(d.result ?? d.error); wait.delete(d.id) }
  if (d.method === 'Network.requestWillBeSent') { const u = d.params.request.url; if (!u.startsWith(`http://127.0.0.1:${port}/`) && !u.startsWith('data:')) foreign.add(u) }
  if (d.method === 'Network.responseReceived' && d.params.response.status >= 400) failed.add(d.params.response.url) }
const send = (method, params = {}) => new Promise(r => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })) })
const js = async e => (await send('Runtime.evaluate', { expression: e, awaitPromise: true, returnByValue: true, userGesture: true })).result.value
await send('Network.enable'); await send('Page.enable')
for (const width of [1440, 390]) for (const look of ['light', 'dark']) {
  await send('Emulation.setDeviceMetricsOverride', { width, height: 900, deviceScaleFactor: width === 390 ? 2 : 1, mobile: width === 390 })
  await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: look }] })
  await send('Page.navigate', { url: `http://127.0.0.1:${port}/` }); await sleep(2000)
  await js(`document.querySelector('#demo').scrollIntoView({block:'center',behavior:'instant'})`); await sleep(1500)
  const { data } = await send('Page.captureScreenshot', { format: 'png' }); fs.writeFileSync(`${out}/web-${width}-${look}.png`, Buffer.from(data, 'base64'))
  console.log(width, look, 'overflow px:', await js('document.documentElement.scrollWidth - innerWidth'), 'order:', await js(`[...document.querySelectorAll('main > section')].slice(0,2).map(s=>s.id||s.getAttribute('aria-labelledby')).join(' > ')`))
}
console.log('plays:', await js(`(async()=>{const v=document.querySelector('#demo video');v.muted=true;await v.play();await new Promise(r=>setTimeout(r,1500));return v.currentTime.toFixed(1)+' s at '+v.videoWidth+'x'+v.videoHeight})()`))
console.log('foreign requests:', [...foreign], 'failed:', [...failed])
ws.close(); chrome.kill(); srv.kill(); await sleep(500); fs.rmSync(`${out}/profile`, { recursive: true, force: true }); process.exit(0)
