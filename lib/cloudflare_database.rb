require "sqlite3"
require_relative "cloudflare_storage"

# D1 has no interactive BEGIN/COMMIT. For this single-editor site, run Rails
# transactions against a disposable SQLite working copy. SQLite rolls back the
# journal triggers along with the row changes. Only D1 can acknowledge a save.
class CloudflareDatabase
  def initialize(app)
    @app = app
    @lock = Mutex.new
  end

  def call(env)
    return @app.call(env) if env["PATH_INFO"] == "/up"

    @lock.synchronize do
      refresh unless @revision && @revision == CloudflareStorage.read("/revision").fetch("revision")
      Thread.current[:r2_deletes] = []
      response = @app.call(env)
      if response.first >= 500
        @revision = nil
      else
        persist
        Thread.current[:r2_deletes].each do |key|
          CloudflareStorage.call(Net::HTTP::Delete.new("/files/#{key}"))
        rescue StandardError => error
          Rails.logger.warn("R2 cleanup failed (#{error.class})")
        end
      end
      response
    rescue CloudflareStorage::Conflict
      @revision = nil
      [ 409, { "content-type" => "text/plain", "cache-control" => "no-store" }, [ "Another edit was saved. Reload and try again." ] ]
    rescue StandardError
      @revision = nil
      raise
    ensure
      Thread.current[:r2_deletes] = nil
    end
  end

  private

  def refresh
    snapshot = CloudflareStorage.read("/snapshot")
    unless @db
      path = ActiveRecord::Base.connection_db_config.database
      @db = SQLite3::Database.new(path)
      @db.busy_timeout = 5_000
      @db.execute("PRAGMA foreign_keys=ON")
      @db.execute("PRAGMA journal_mode=WAL")
      Dir[Rails.root.join("db/d1/*.sql")].sort.each { |file| @db.execute_batch(File.read(file)) }
      @db.execute("CREATE TABLE changes (action TEXT, target TEXT, data TEXT)")
      snapshot.fetch("tables").each_key { |name| track(name) }
    end

    @db.transaction do
      @db.execute("PRAGMA defer_foreign_keys=ON")
      snapshot.fetch("tables").each do |name, rows|
        @db.execute("DELETE FROM \"#{name}\"")
        rows.each do |row|
          fields = row.keys.map { |field| %("#{field}") }.join(",")
          @db.execute("INSERT INTO \"#{name}\" (#{fields}) VALUES (#{([ '?' ] * row.size).join(',')})", row.values)
        end
      end
      JSON.parse(snapshot.fetch("sequences")).each do |name, seq|
        @db.execute("DELETE FROM sqlite_sequence WHERE name=?", [ name ])
        @db.execute("INSERT INTO sqlite_sequence (name,seq) VALUES (?,?)", [ name, seq ])
      end
      @db.execute("DELETE FROM changes")
    end
    @revision = snapshot.fetch("revision")
  end

  def track(table)
    columns = @db.table_info(table).map { |column| column.fetch("name") }
    row = columns.map { |name| %('#{name}', NEW."#{name}") }.join(", ")
    { insert: row, update: row, delete: "'id', OLD.id" }.each do |action, fields|
      @db.execute(<<~SQL)
        CREATE TRIGGER track_#{table}_#{action} AFTER #{action} ON "#{table}"
        BEGIN
          INSERT INTO changes VALUES ('#{action}', '#{table}', json_object(#{fields}));
        END
      SQL
    end
  end

  def persist
    changes = @db.execute("SELECT action, target, data FROM changes ORDER BY rowid")
    return if changes.empty?

    sequences = @db.execute("SELECT name,seq FROM sqlite_sequence").to_h
    @revision = CloudflareStorage.commit(revision: @revision, sequences: sequences,
      changes: changes.map { |action, table, data| [ action, table, JSON.parse(data) ] })
    @db.execute("DELETE FROM changes")
  end
end
