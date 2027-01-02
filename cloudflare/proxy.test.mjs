import assert from "node:assert/strict"
import test from "node:test"
import { filterTraffic, forwardRequest, serve } from "./proxy.mjs"

const origin = "https://site.example"

const allow = { limit: async () => ({ success: true }) }
const bindings = { LOGIN_LIMIT: allow, ORIGIN_LIMIT: allow, TURNSTILE_SITE_KEY: "public", TURNSTILE_SECRET: "test" }
const signIn = (token = "captcha", path = "/admin/sign-in") => {
  const body = new URLSearchParams({ "cf-turnstile-response": token, password: "form-only" })
  return new Request(origin + path, { method: "POST", body,
    headers: { "cf-connecting-ip": "192.0.2.1", "content-length": String(body.toString().length) } })
}

test("rejects unrelated scans, public writes and internal storage paths before Rails", async () => {
  for (const path of ["/.env", "/wp-login.php", "/snapshot", "/files/upload", "/admin/sign-in.json"]) {
    assert.equal((await filterTraffic(new Request(origin + path), {})).status, 404)
  }
  assert.equal((await filterTraffic(signIn("x", "/blog"), {})).status, 404)
  for (const path of ["/", "/admin/posts/test/edit", "/admin/sign-in", "/blog/a-post", "/share/posts/a-post.png"]) {
    assert.equal(await filterTraffic(new Request(origin + path), bindings), undefined)
  }
})

test("rate limits login submissions before verification and limits other requests separately", async () => {
  const deny = { limit: async ({ key }) => ({ success: key !== "192.0.2.1" }) }
  const result = await filterTraffic(signIn(), { ...bindings, LOGIN_LIMIT: deny }, assert.fail)
  assert.equal(result.status, 429)
  assert.equal(result.headers.get("retry-after"), "60")
  const get = new Request(origin, { headers: { "cf-connecting-ip": "192.0.2.1" } })
  assert.equal((await filterTraffic(get, { ...bindings, ORIGIN_LIMIT: deny })).status, 429)
})

test("requires a valid Turnstile result for this hostname and login action, preserving the Rails form", async () => {
  const valid = { success: true, action: "cms_login", hostname: "site.example" }
  const request = signIn()
  const response = await filterTraffic(request, bindings, async (url, { body }) => {
    assert.equal(url, "https://challenges.cloudflare.com/turnstile/v0/siteverify")
    assert.deepEqual(Object.fromEntries(body), { secret: "test", response: "captcha", remoteip: "192.0.2.1" })
    return Response.json(valid)
  })
  assert.equal(response, undefined)
  assert.equal((await request.formData()).get("password"), "form-only")
  for (const bad of [{ success: false }, { action: "other" }, { hostname: "elsewhere.example" }]) {
    const answer = await filterTraffic(signIn("token", "/admin/sign-in/"), bindings, () => Response.json({ ...valid, ...bad }))
    assert.equal(answer.status, 403)
  }
  assert.equal((await filterTraffic(signIn(""), bindings, assert.fail)).status, 403)
  assert.equal((await filterTraffic(signIn(), { ...bindings, TURNSTILE_SECRET: "" })).status, 503)
  assert.equal((await filterTraffic(signIn(), bindings, () => Promise.reject(new Error()))).status, 503)
})

test("preserves the CMS form and public origin, replacing untrusted proxy headers", async () => {
  const request = new Request(origin + "/admin/posts?draft=1", {
    method: "POST",
    headers: {
      "cookie": "session=test", "origin": origin, "cf-connecting-ip": "192.0.2.1",
      "forwarded": "host=invalid.example", "x-forwarded-host": "invalid.example",
      "x-forwarded-for": "192.0.2.2", "x-forwarded-proto": "http"
    },
    body: "title=hello"
  })
  const result = forwardRequest(request)
  assert.equal(result.url, "http://container/admin/posts?draft=1")
  assert.equal(result.method, "POST")
  assert.equal(await result.text(), "title=hello")
  assert.equal(result.headers.get("cookie"), "session=test")
  assert.equal(result.headers.get("origin"), origin)
  assert.equal(result.headers.get("x-forwarded-host"), "site.example")
  assert.equal(result.headers.get("x-forwarded-proto"), "https")
  assert.equal(result.headers.get("x-forwarded-for"), "192.0.2.1")
  assert.equal(result.headers.has("forwarded"), false)
})

function site(headers = { "cache-control": "public, max-age=0, s-maxage=300" }, status = 200) {
  const entries = new Map()
  let count = 0
  const app = { fetch: () => new Response(String(++count), { status, headers }) }
  const cache = { match: key => entries.get(key)?.clone(), put: (key, value) => entries.set(key, value) }
  const ctx = { waitUntil() {} }
  return async (path, options, release = "first") => {
    const response = await serve(new Request(origin + path, options), app, cache, ctx, release)
    return response.text()
  }
}

test("cache hits spare Rails and respect query parameters and releases", async () => {
  const visit = site()
  assert.equal(await visit("/blog?topic=Rails"), "1")
  assert.equal(await visit("/blog?topic=Rails"), "1")
  assert.equal(await visit("/blog?topic=Ruby"), "2")
  assert.equal(await visit("/blog?topic=Rails", {}, "next"), "3")
})

test("never serves CMS requests, health checks or session traffic from cache", async () => {
  const visit = site()
  for (const path of ["/admin", "/admin/sign-in", "/admin/preview", "/up"]) {
    assert.notEqual(await visit(path), await visit(path))
  }
  const home = await visit("/")
  for (const header of ["cookie", "authorization", "range", "turbo-frame"]) {
    assert.notEqual(await visit("/", { headers: { [header]: "test" } }), home)
  }
  assert.notEqual(await visit("/", { method: "POST" }), home)
  assert.equal(await visit("/"), home)
})

test("does not store cookies, private responses, redirects or failures", async () => {
  for (const headers of [{}, { "cache-control": "private" }, { "cache-control": "public, no-store" },
    { "cache-control": "public", "set-cookie": "session=test" }]) {
    const visit = site(headers)
    assert.notEqual(await visit("/"), await visit("/"))
  }
  for (const code of [302, 500]) {
    const visit = site(undefined, code)
    assert.notEqual(await visit("/blog"), await visit("/blog"))
  }
})
