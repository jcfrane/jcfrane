-- Shared by D1 and the disposable SQLite working copy. Use additive migrations
-- so an older release can finish requests during a rollout.
CREATE TABLE cms_state (
  id INTEGER PRIMARY KEY CHECK(id = 1),
  revision TEXT NOT NULL,
  sequences TEXT NOT NULL
);
INSERT INTO cms_state VALUES (1, 'initial', '{}');

CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT NOT NULL UNIQUE, password_digest TEXT NOT NULL,
  created_at datetime NOT NULL, updated_at datetime NOT NULL
);
CREATE TABLE sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  created_at datetime NOT NULL, updated_at datetime NOT NULL
);
CREATE INDEX sessions_user ON sessions(user_id);
CREATE TABLE posts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL, slug TEXT NOT NULL UNIQUE,
  summary TEXT NOT NULL DEFAULT '', body TEXT NOT NULL DEFAULT '',
  tags JSON NOT NULL DEFAULT '[]' CHECK(json_valid(tags)),
  published_at datetime, published boolean NOT NULL DEFAULT 0,
  created_at datetime NOT NULL, updated_at datetime NOT NULL
);
CREATE INDEX posts_date ON posts(published_at);
CREATE TABLE projects (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL, section TEXT NOT NULL DEFAULT 'open_source',
  summary TEXT NOT NULL DEFAULT '', url TEXT NOT NULL DEFAULT '',
  language TEXT NOT NULL DEFAULT '', stars INTEGER,
  on_home_page boolean NOT NULL DEFAULT 0, position INTEGER NOT NULL DEFAULT 0,
  created_at datetime NOT NULL, updated_at datetime NOT NULL
);
CREATE TABLE pages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  key TEXT NOT NULL UNIQUE, heading TEXT NOT NULL,
  introduction TEXT NOT NULL DEFAULT '', away_from_keyboard TEXT NOT NULL DEFAULT '',
  server_tools TEXT NOT NULL DEFAULT '', browser_tools TEXT NOT NULL DEFAULT '',
  phone_tools TEXT NOT NULL DEFAULT '', photo_description TEXT NOT NULL DEFAULT '',
  search_title TEXT NOT NULL DEFAULT '', summary TEXT NOT NULL DEFAULT '',
  created_at datetime NOT NULL, updated_at datetime NOT NULL
);
CREATE TABLE settings (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  site_name TEXT NOT NULL DEFAULT 'JC Frane',
  summary TEXT NOT NULL DEFAULT 'I build software and write down how it went.',
  github_url TEXT NOT NULL DEFAULT 'https://github.com/jcfrane',
  email TEXT NOT NULL DEFAULT '', x_username TEXT NOT NULL DEFAULT '',
  google_verification TEXT NOT NULL DEFAULT '', listed_in_search boolean NOT NULL DEFAULT 1,
  created_at datetime NOT NULL, updated_at datetime NOT NULL
);
CREATE TABLE images (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at datetime NOT NULL, updated_at datetime NOT NULL
);
CREATE TABLE active_storage_blobs (
  id INTEGER PRIMARY KEY AUTOINCREMENT, key TEXT NOT NULL UNIQUE,
  filename TEXT NOT NULL, content_type TEXT, metadata TEXT, service_name TEXT NOT NULL,
  byte_size INTEGER NOT NULL, checksum TEXT, created_at datetime NOT NULL
);
CREATE TABLE active_storage_attachments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL, record_type TEXT NOT NULL, record_id INTEGER NOT NULL,
  blob_id INTEGER NOT NULL REFERENCES active_storage_blobs(id), created_at datetime NOT NULL,
  UNIQUE(record_type, record_id, name, blob_id)
);
CREATE INDEX attachments_blob ON active_storage_attachments(blob_id);
CREATE TABLE active_storage_variant_records (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  blob_id INTEGER NOT NULL REFERENCES active_storage_blobs(id),
  variation_digest TEXT NOT NULL, UNIQUE(blob_id, variation_digest)
);
