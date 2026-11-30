import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
const source = await readFile(new URL('../website/coming-soon/_worker.js', import.meta.url), 'utf8');
const { default: worker } = await import(`data:text/javascript;base64,${Buffer.from(source).toString('base64')}`);
// Synthetic test fixture only; no deployed credential is created or recorded.
const password = 'fixture-only-value';
let assetCalls = 0;
const env = { SITE_PASSWORD: password, ASSETS: { fetch: async () => {
  assetCalls++;
  return new Response('private asset', { headers: { 'Cache-Control': 'public, max-age=3600' } });
} } };
const request = (path, value) => new Request(`https://example.test${path}`, {
  headers: value ? { Authorization: value } : {},
});
for (const path of ['/', '/index.html', '/pipe-wire-logo.png', '/nested/file']) {
  for (const header of [undefined, 'Basic !!!', 'Bearer other', `Basic ${btoa('wrong:wrong')}`]) {
    const response = await worker.fetch(request(path, header), env);
    assert.equal(response.status, 401);
    assert.match(response.headers.get('WWW-Authenticate'), /^Basic /);
    assert.equal(response.headers.get('Cache-Control'), 'private, no-store');
  }
}
assert.equal(assetCalls, 0);
for (const missing of [undefined, '', 'short']) {
  const response = await worker.fetch(request('/', undefined), { ...env, SITE_PASSWORD: missing });
  assert.equal(response.status, 503);
}
assert.equal(assetCalls, 0);
const allowed = await worker.fetch(request('/pipe-wire-logo.png', `Basic ${btoa(`pipeandwire:${password}`)}`), env);
assert.equal(allowed.status, 200);
assert.equal(await allowed.text(), 'private asset');
assert.equal(allowed.headers.get('Cache-Control'), 'private, no-store');
assert.equal(assetCalls, 1);
console.log('Private placeholder: 20 authorization cases passed.');
