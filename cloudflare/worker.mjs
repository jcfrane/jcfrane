import { DurableObject, WorkerEntrypoint } from "cloudflare:workers"
import { filterTraffic, forwardRequest, serve } from "./proxy.mjs"
import { database, files } from "./storage.mjs"

const idleTimeout = 60_000

export class Storage extends WorkerEntrypoint {
  fetch(request) {
    const url = new URL(request.url)
    if (url.hostname !== "storage.internal") return new Response(null, { status: 403 })
    return url.pathname.startsWith("/files/") ? files(request, this.env.UPLOADS) : database(request, this.env.DB)
  }
}

export class RailsApp extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env)
    if (ctx.container.running) {
      ctx.blockConcurrencyWhile(() => ctx.container.setInactivityTimeout(idleTimeout))
    }
  }

  async fetch(request) {
    // Concurrent requests share the same cold start. Never retry a CMS write.
    this.starting ??= this.ready().finally(() => { this.starting = undefined })
    const port = await this.starting
    return port.fetch(forwardRequest(request))
  }

  async ready() {
    const container = this.ctx.container
    if (container.running && this.readyPort) return this.readyPort
    this.readyPort = undefined
    if (!container.running) {
      if (!this.env.SECRET_KEY_BASE) throw new Error("Missing SECRET_KEY_BASE")
      await container.interceptOutboundHttp("storage.internal", this.ctx.exports.Storage)
      container.start({
        image: container.images.web,
        instance: { vcpu: 0.5, memoryMib: 768, diskMb: 2000 },
        enableInternet: false,
        env: {
          SECRET_KEY_BASE: this.env.SECRET_KEY_BASE,
          CLOUDFLARE_STORAGE: "http://storage.internal",
          TURNSTILE_SITE_KEY: this.env.TURNSTILE_SITE_KEY || ""
        }
      })
      await container.setInactivityTimeout(idleTimeout)
    }

    const port = container.getTcpPort(3000)
    const deadline = Date.now() + 60_000
    while (container.running && Date.now() < deadline) {
      try {
        const response = await port.fetch("http://container/up", { signal: AbortSignal.timeout(1000) })
        await response.body?.cancel()
        if (response.ok) {
          this.readyPort = port
          return port
        }
      } catch {
        // The process can be running before Puma has bound its port.
      }
      await scheduler.wait(250)
    }
    throw new Error("Rails did not become ready")
  }
}

export default {
  async fetch(request, env, ctx) {
    const denied = await filterTraffic(request, env)
    if (denied) return denied
    // A single instance per release. The previous image can finish its requests and sleep.
    const app = env.RAILS.getByName(env.RELEASE.id, { locationHint: "apac" })
    const response = await serve(request, app, caches.default, ctx, env.RELEASE.id)
    const url = new URL(request.url)
    const outgoing = new Response(response.body, response)
    if (url.hostname.endsWith(".workers.dev")) outgoing.headers.set("X-Robots-Tag", "noindex")
    if (url.pathname === "/up") {
      outgoing.headers.set("Cache-Control", "no-store")
      outgoing.headers.set("X-Release", env.RELEASE.tag || env.RELEASE.id)
    }
    return outgoing
  }
}
