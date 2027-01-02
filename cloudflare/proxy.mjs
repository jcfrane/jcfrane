const publicRoutes = /^\/(?:about|projects|blog(?:\/[a-z0-9-]+)?|feed\.xml|robots\.txt|sitemap\.xml|images\/\d+|icon\.(?:svg|png)|share\/(?:site|pages\/[a-z-]+|posts\/[a-z0-9-]+)\.png|up)?\/?$/
const files = /^\/(?:assets\/[\w./-]+|rails\/active_storage\/(?:blobs|representations)\/proxy\/.+)$/
const admin = /^\/admin(?:\/(?:sign-in|sign-out|settings|preview|share-image\.png|images|(?:posts|pages|projects)(?:\/[a-z0-9-]+(?:\/(?:edit|move))?)?))?\/?$/

export async function filterTraffic(request, env, verify = fetch) {
  const url = new URL(request.url)
  const path = url.pathname
  const read = ["GET", "HEAD"].includes(request.method)
  const cms = admin.test(path)
  if (!cms && !(read && (publicRoutes.test(path) || files.test(path)))) {
    return new Response("Not found", { status: 404 })
  }

  const key = request.headers.get("CF-Connecting-IP") || "local"
  const login = !read && /^\/admin\/sign-in\/?$/.test(path)
  const limiter = login ? env.LOGIN_LIMIT : env.ORIGIN_LIMIT
  if (!(await limiter.limit({ key })).success) {
    return new Response("Try again in a minute.", { status: 429, headers: { "Retry-After": "60" } })
  }
  if (!login) return
  if (!env.TURNSTILE_SITE_KEY || !env.TURNSTILE_SECRET) return new Response("Sign-in unavailable", { status: 503 })
  if (Number(request.headers.get("content-length")) > 16384) return new Response(null, { status: 413 })
  if (!request.headers.has("content-length")) return new Response(null, { status: 411 })
  const form = await request.clone().formData().catch(() => null)
  const token = form?.get("cf-turnstile-response")
  if (typeof token === "string" && token.length > 0 && token.length <= 2048) {
    try {
      const response = await verify("https://challenges.cloudflare.com/turnstile/v0/siteverify", {
        method: "POST", signal: AbortSignal.timeout(5000),
        body: new URLSearchParams({ secret: env.TURNSTILE_SECRET, response: token, remoteip: key })
      })
      const result = await response.json()
      if (response.ok && result.success && result.hostname === url.hostname && result.action === "cms_login") return
    } catch {
      return new Response("Verification unavailable. Try again later.", { status: 503 })
    }
  }
  return new Response("Verification failed. Reload the sign-in page and try again.", { status: 403 })
}

export function forwardRequest(request) {
  const url = new URL(request.url)
  const host = url.host
  url.protocol = "http:"
  url.host = "container"
  url.port = ""
  const forwarded = new Request(url, request)
  for (const header of ["host", "forwarded", "x-forwarded-port", "x-forwarded-for", "x-real-ip", "x-forwarded-scheme", "x-forwarded-ssl"]) {
    forwarded.headers.delete(header)
  }
  forwarded.headers.set("x-forwarded-host", host)
  forwarded.headers.set("x-forwarded-proto", "https")
  const client = request.headers.get("cf-connecting-ip")
  if (client) forwarded.headers.set("x-forwarded-for", client)
  return forwarded
}

// Only cache explicitly public responses from the site's read-only routes.
const publicPath = /^\/(?:about|projects|blog(?:\/[a-z0-9-]+)?|feed\.xml|robots\.txt|sitemap\.xml|(?:assets|share|rails\/active_storage\/(?:blobs|representations)\/proxy)\/.+)?$/

export async function serve(request, app, cache, ctx, release) {
  const url = new URL(request.url)
  if (request.method !== "GET" || !publicPath.test(url.pathname) ||
      ["authorization", "cookie", "range", "turbo-frame"].some(key => request.headers.has(key))) {
    return app.fetch(request)
  }

  url.pathname = `/__release/${release}${url.pathname}`
  const cached = await cache.match(url.href)
  if (cached) return cached

  const response = await app.fetch(request)
  const policy = response.headers.get("cache-control") || ""
  if (response.status === 200 && /\bpublic\b/i.test(policy) &&
      !/private|no-store|no-cache/i.test(policy) && !response.headers.has("set-cookie")) {
    ctx.waitUntil(cache.put(url.href, response.clone()))
  }
  return response
}
