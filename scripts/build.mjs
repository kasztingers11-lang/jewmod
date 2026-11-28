import { readFile, stat } from 'node:fs/promises';
const html = await readFile(new URL('../public/index.html', import.meta.url), 'utf8');
const loader = await readFile(new URL('../public/loader.lua', import.meta.url), 'utf8');
const expected = 'https://flowauth.net/v1/loaders/56265b6f33860b070090db29d343e59a.lua';
if (!loader.includes(expected) || !loader.includes('neoperroFlowAuthActive:ApplyConfig(') || !loader.includes("neoperroFlowAuthActive.Version=='3.2.28'") || !loader.includes("_G.NeoperroLoader={['3.2.28']=launch}") || html.includes('<script') || html.includes('<button') || html.includes('<pre')) {
  throw new Error('The homepage must be branding only and the loader must forward the key to the confirmed FlowAuth script.');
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
