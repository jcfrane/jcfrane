// This module is reached only through a private container outbound intercept.
// D1 owns all records. Blobs stay in the private R2 binding, outside the database.
const tables = ["users", "sessions", "posts", "projects", "pages", "settings", "images",
  "active_storage_blobs", "active_storage_attachments", "active_storage_variant_records"]

function mutation(db, [operation, table, row]) {
  const columns = Object.keys(row)
  if (!tables.includes(table) || !columns.every(column => /^[a-z_]+$/.test(column)) ||
      !Number.isSafeInteger(row.id)) throw new Error("Invalid CMS row")
  if (operation === "delete") return db.prepare(`DELETE FROM ${table} WHERE id = ?`).bind(row.id)
  if (operation === "insert") {
    const params = columns.map(() => "?").join(",")
    return db.prepare(`INSERT INTO ${table} (${columns.join(",")}) VALUES (${params})`).bind(...Object.values(row))
  }
  if (operation !== "update") throw new Error("Invalid CMS operation")
  const fields = columns.filter(k => k !== "id")
  return db.prepare(`UPDATE ${table} SET ${fields.map(k => k + "=?").join(",")} WHERE id=?`)
    .bind(...fields.map(k => row[k]), row.id)
}

export async function database(request, db) {
  const path = new URL(request.url).pathname
  const state = db.prepare("SELECT revision, sequences FROM cms_state WHERE id=1")
  if (path === "/revision" && request.method === "GET") return Response.json(await state.first())
  if (path === "/snapshot" && request.method === "GET") {
    const [current, ...rows] = await db.batch([state, ...tables.map(t => db.prepare(`SELECT * FROM ${t}`))])
    return Response.json({ ...current.results[0], tables: Object.fromEntries(tables.map((t, i) => [t, rows[i].results])) })
  }
  if (path === "/commit" && request.method === "POST") {
    const { revision, sequences, changes } = await request.json()
    const next = crypto.randomUUID()
    // A stale writer violates NOT NULL. D1 then rolls the whole batch back.
    const guard = db.prepare(`INSERT OR REPLACE INTO cms_state(id,revision,sequences)
      VALUES (1, CASE WHEN (SELECT revision FROM cms_state WHERE id=1) = ? THEN ? END, ?)`)
      .bind(revision, next, JSON.stringify(sequences))
    try {
      await db.batch([guard, ...changes.map(change => mutation(db, change))])
    } catch (error) {
      if ((await state.first())?.revision !== revision) return new Response(null, { status: 409 })
      throw error
    }
    return Response.json({ revision: next })
  }
  return new Response(null, { status: 404 })
}

export async function files(request, bucket) {
  const key = new URL(request.url).pathname.slice("/files/".length)
  if (!/^[a-zA-Z0-9_-]+$/.test(key)) return new Response(null, { status: 400 })
  switch (request.method) {
    case "PUT":
      await bucket.put(key, request.body, { md5: Uint8Array.from(atob(request.headers.get("content-md5")), c => c.charCodeAt(0)) })
      return new Response(null, { status: 201 })
    case "GET": {
      const file = await bucket.get(key, { range: request.headers })
      return file ? new Response(file.body) : new Response(null, { status: 404 })
    }
    case "HEAD":
      return new Response(null, { status: await bucket.head(key) ? 200 : 404 })
    case "DELETE":
      await bucket.delete(key)
      return new Response(null, { status: 204 })
    default:
      return new Response(null, { status: 405 })
  }
}
