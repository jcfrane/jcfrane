import assert from "node:assert/strict"
import { readFile, readdir } from "node:fs/promises"
import { after, before, test } from "node:test"
import { Miniflare, convertV4MiniflareOptions } from "miniflare"
import { database } from "./storage.mjs"

const local = new Miniflare(convertV4MiniflareOptions({
  cf: false, compatibilityDate: "2026-12-01",
  modules: [
    { type: "ESModule", path: "cloudflare/test-worker.mjs", contents: `
        import { files } from "./storage.mjs"
        export default { fetch(request, env) { return files(request, env.UPLOADS) } }
      ` },
    { type: "ESModule", path: "cloudflare/storage.mjs" }
  ],
  d1Databases: ["DB"], r2Buckets: ["UPLOADS"]
}))
const internal = "http://storage.internal"
let db
before(async () => {
  db = await local.getD1Database("DB")
  for (const file of (await readdir("db/d1")).filter(f => f.endsWith(".sql")).sort()) {
    const schema = await readFile("db/d1/" + file, "utf8")
    const statements = schema.split(";").map(sql => sql.trim()).filter(Boolean)
    await db.batch(statements.map(sql => db.prepare(sql)))
  }
})
after(async () => { await local.dispose() })

const snapshot = async () => (await database(new Request(internal + "/snapshot"), db)).json()
const commit = (revision, changes) => database(new Request(internal + "/commit", {
  method: "POST", body: JSON.stringify({ revision, changes, sequences: { posts: 1 } })
}), db)
const post = { id: 1, title: "Hello", slug: "hello", tags: '["D1"]', created_at: "2027-01-02", updated_at: "2027-01-02" }

test("D1 restores the rows and sequences and rolls back stale or failed batches", async () => {
  const first = await snapshot()
  assert.deepEqual(first.tables.users, [])
  const inserted = await commit(first.revision, [["insert", "posts", post]])
  const { revision } = await inserted.json()
  assert.notEqual(first.revision, revision)
  assert.equal((await commit(first.revision, [["delete", "posts", { id: 1 }]])).status, 409)
  await assert.rejects(commit(revision, [
    ["update", "posts", { ...post, title: "Uncommitted" }], ["insert", "posts", { ...post, id: 2 }]
  ]), /UNIQUE/)
  const next = await snapshot()
  assert.equal(next.revision, revision)
  assert.equal(next.tables.posts[0].title, "Hello")
  assert.deepEqual(JSON.parse(next.sequences), { posts: 1 })
  assert.equal((await commit(revision, [["delete", "posts", { id: 1 }]])).status, 200)
  assert.deepEqual((await snapshot()).tables.posts, [])
})

test("R2 stores validated uploads, serves byte ranges and deletes private blobs", async () => {
  const file = (method, headers, body) => local.dispatchFetch(internal + "/files/example", { method, headers, body })
  assert.equal((await file("HEAD")).status, 404)
  assert.equal((await file("PUT", { "content-md5": "XUFAKrxLKna5cZ2REBfFkg==" }, "hello")).status, 201)
  assert.equal((await file("HEAD")).status, 200)
  assert.equal(await (await file("GET", { range: "bytes=1-3" })).text(), "ell")
  assert.equal((await file("DELETE")).status, 204)
  assert.equal((await file("HEAD")).status, 404)
})
