import { AppRegistry, NativeModules, NativeEventEmitter } from 'react-native';
import { name as appName } from './app.json';
const { QPSlow, QPVictim, QPMain, QPSlowOwn } = NativeModules; const QPOwnQueue = NativeModules.QPOwnQueue || QPMain;
const N = 35, MS = 1100;
const t = () => Date.now();
const arch = (global.RN$Bridgeless || global.nativeFabricUIManager) ? 'new' : 'old';
async function timed(fn) { const s = t(); await fn(); return t() - s; }
async function scenario(label, slowMod) {
  const res = { label };
  const t0 = t();
  const slowDone = [];
  const slows = Array.from({ length: N }, () => slowMod.slow(MS).then(() => slowDone.push(t() - t0)));
  await new Promise(r => setTimeout(r, 300));
  const events = [];
  const sub = new NativeEventEmitter(QPMain).addListener('qpEvent', e => events.push(t() - e.sentAt));
  QPMain.scheduleEvent(100);
  const [victim, main, own] = await Promise.all([
    timed(() => QPVictim.ping()),
    timed(() => QPMain.ping()),
    timed(() => QPOwnQueue.ping()),
  ]);
  res.pingVictimNoQueue_ms = victim;
  res.pingMainQueue_ms = main;
  res.pingOwnQueue_ms = own;
  await Promise.all(slows);
  res.totalSlow_ms = t() - t0;
  res.eventLatency_ms = events[0];
  sub.remove();
  return res;
}
async function run() {
  await new Promise(r => setTimeout(r, 3000));
  const results = { arch, N, MS };
  results.s1 = await scenario('slow on module WITHOUT methodQueue', QPSlow);
  results.s2 = await scenario('slow on module WITH own methodQueue (workaround)', QPSlowOwn);
  QPMain.report(JSON.stringify(results, null, 2));
}
let started = false;
function App() { if (!started) { started = true; run(); } return null; }
AppRegistry.registerComponent(appName, () => App);
