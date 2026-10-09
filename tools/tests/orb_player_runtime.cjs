// Controlled browser lifecycle, not a layout or native accessibility engine.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync('docs/design/mockups/root-screens.html', 'utf8');
const block = source.match(/<script id="thinking-orbs-player">([\s\S]*?)<\/script>/);
assert.ok(block, 'The mockup must embed its lifecycle-aware library renderer');
let now = 0, timerID = 0, frames = [], timers = new Map(), visibleCallback;
const events = {}, mediaEvents = {};
const document = { hidden: false, addEventListener: (n, f) => events[n] = f, removeEventListener: n => delete events[n] };
const media = { matches: false, addEventListener: (n, f) => mediaEvents[n] = f, removeEventListener: n => delete mediaEvents[n] };
const window = { devicePixelRatio: 3, matchMedia: () => media,
 ThinkingOrbsEngine: { resolvePreset: (s, z) => ({mode:s, speed:1, opts:{}}), MODE_DRAWS: {working: (_c, _s, t) => frames.push(t)} } };
const ctx = {setTransform(){}, clearRect(){}};
const canvas = {getContext: () => ctx, isConnected: true};
const context = vm.createContext({window, document, performance:{now:()=>now},
 IntersectionObserver: class {constructor(f) {visibleCallback=f;} observe(){} disconnect(){ visibleCallback=null; }},
 setTimeout(f) {timers.set(++timerID,f);return timerID;},clearTimeout(id){timers.delete(id);}});
vm.runInContext(block[1], context);
const phase = {elapsed:0};
const make = opts => window.createThinkingOrbPlayer(canvas, {state:'working', size:20, dark:false, phase, ...opts});
const visible = () => visibleCallback([{isIntersecting:true}]);
const tick = ms => {now += ms; const callbacks=[...timers.values()];timers.clear();callbacks.forEach(f=>f());};
let player = make();
assert.equal(timers.size,0,'No animation before visibility is known'); visible();
tick(100); assert.ok(frames.at(-1)>0); assert.equal(canvas.width,40,'DPR must be capped at 2');
visibleCallback([{isIntersecting:false}]); const stopped=frames.length, saved=phase.elapsed;
tick(10000); assert.equal(frames.length,stopped); assert.equal(timers.size,0);
visible(); assert.equal(frames.at(-1),saved/1000,'Offscreen time cannot advance phase');
document.hidden=true;events.visibilitychange();tick(5000);assert.equal(timers.size,0);
document.hidden=false;events.visibilitychange();assert.equal(frames.at(-1),saved/1000);
media.matches=true;mediaEvents.change();const still=frames.at(-1);tick(5000);assert.equal(frames.at(-1),still);assert.equal(timers.size,0);
media.matches=false;mediaEvents.change();assert.equal(frames.at(-1),saved/1000);
player.dispose();assert.equal(timers.size,0);assert.equal(Object.keys(events).length,0);assert.equal(Object.keys(mediaEvents).length,0);
player=make({paused:true});visible();tick(5000);assert.equal(timers.size,0);assert.equal(frames.at(-1),saved/1000);player.dispose();
player=make({reduced:true});visible();tick(5000);assert.equal(timers.size,0);player.dispose();
player=make({active:false});visible();tick(5000);assert.equal(timers.size,0);player.dispose();
console.log('Lifecycle: visibility, pause, background, Reduce Motion, resume, disposal passed');
