import { readFile, stat } from 'node:fs/promises';
const html = await readFile(new URL('../public/index.html', import.meta.url), 'utf8');
const loader = await readFile(new URL('../public/loader.lua', import.meta.url), 'utf8');
const expected = 'return loadstring(game:HttpGet("https://cdn.luaprotect.dev/u/2c73a5/KJLWfD2B296u1OIj"))()';
if (loader.trim() !== expected || html.includes('<script') || html.includes('<button') || html.includes('<pre')) {
  throw new Error('The homepage must be branding only and the loader must forward to the confirmed LuaProtect script.');
}
for (const name of ['neoperro-eyes.png', 'neoperro-wordmark.png']) {
  const file = await stat(new URL('../public/assets/' + name, import.meta.url));
  if (!file.size) throw new Error('Missing branding asset: ' + name);
}
const config = JSON.parse(await readFile(new URL('../vercel.json', import.meta.url), 'utf8'));
if (!config.rewrites.some(rule => rule.source === '/loader' && rule.destination === '/loader.lua')) {
  throw new Error('Missing raw Lua loader route.');
}
console.log('Validated branding-only homepage, raw Lua route and branding assets.');
