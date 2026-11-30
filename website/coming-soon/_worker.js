// Cloudflare Pages advanced-mode gate. Set SITE_PASSWORD as an encrypted
// production/preview secret. No page or asset is served until configured.
const PRIVATE_HEADERS = {
  'Cache-Control': 'private, no-store',
  'X-Robots-Tag': 'noindex, nofollow',
};

export default {
  async fetch(request, env) {
    if (typeof env.SITE_PASSWORD !== 'string' || env.SITE_PASSWORD.length < 12) {
      return new Response('Private preview is not configured yet.', {
        status: 503, headers: PRIVATE_HEADERS,
      });
    }
    const authorization = request.headers.get('Authorization') || '';
    let credentials = '';
    if (/^Basic /i.test(authorization) && authorization.length < 4096) {
      try {
        const bytes = Uint8Array.from(atob(authorization.slice(6).trim()), c => c.charCodeAt(0));
        credentials = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
      } catch (_) { /* A malformed header is an unauthenticated request. */ }
    }
    const encoder = new TextEncoder();
    const hashes = await Promise.all([
      credentials, `pipeandwire:${env.SITE_PASSWORD}`,
    ].map(value => crypto.subtle.digest('SHA-256', encoder.encode(value))));
    const provided = new Uint8Array(hashes[0]);
    const expected = new Uint8Array(hashes[1]);
    let difference = 0;
    for (let i = 0; i < expected.length; i++) difference |= provided[i] ^ expected[i];
    if (difference !== 0) {
      return new Response('Sign in to view this private preview.', {
        status: 401,
        headers: { ...PRIVATE_HEADERS, 'WWW-Authenticate': 'Basic realm="Pipe & Wire private preview", charset="UTF-8"' },
      });
    }
    const asset = await env.ASSETS.fetch(request);
    const response = new Response(asset.body, asset);
    for (const [key, value] of Object.entries(PRIVATE_HEADERS)) response.headers.set(key, value);
    return response;
  },
};
