require "db"
require "sqlite3"

module Bot
  class Store
    @db : DB::Database

    def initialize(path : String)
      Dir.mkdir_p(File.dirname(path))
      @db = DB.open("sqlite3://#{path}?journal_mode=wal&busy_timeout=5000")
      @db.exec("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)")
      @db.exec("CREATE TABLE IF NOT EXISTS owners (number TEXT PRIMARY KEY)")
      @db.exec("CREATE TABLE IF NOT EXISTS bans (chat TEXT NOT NULL, user TEXT NOT NULL, PRIMARY KEY (chat, user))")
      @db.exec("CREATE TABLE IF NOT EXISTS warns (chat TEXT NOT NULL, user TEXT NOT NULL, total INTEGER NOT NULL, PRIMARY KEY (chat, user))")
    end

    def get(key : String) : String?
      @db.query_one?("SELECT value FROM settings WHERE key = ?", key, as: String)
    end

    def set(key : String, value : String)
      @db.exec("INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value", key, value)
      nil
    end

    def flag(key : String, default : Bool = false) : Bool
      (get(key) || default.to_s) == "true"
    end

    def add_owner(number : String)
      @db.exec("INSERT OR IGNORE INTO owners (number) VALUES (?)", number)
      nil
    end

    def remove_owner(number : String)
      @db.exec("DELETE FROM owners WHERE number = ?", number)
      nil
    end

    def owner?(number : String) : Bool
      !@db.query_one?("SELECT number FROM owners WHERE number = ?", number, as: String).nil?
    end

    def owners : Array(String)
      list = [] of String
      @db.query("SELECT number FROM owners ORDER BY number") do |rs|
        rs.each { list << rs.read(String) }
      end
      list
    end

    def ban(chat : String, user : String)
      @db.exec("INSERT OR IGNORE INTO bans (chat, user) VALUES (?, ?)", chat, user)
      nil
    end

    def unban(chat : String, user : String) : Bool
      @db.exec("DELETE FROM bans WHERE chat = ? AND user = ?", chat, user).rows_affected > 0
    end

    def banned?(chat : String, user : String) : Bool
      !@db.query_one?("SELECT user FROM bans WHERE chat = ? AND user = ?", chat, user, as: String).nil?
    end

    def warn(chat : String, user : String) : Int32
      @db.exec("INSERT INTO warns (chat, user, total) VALUES (?, ?, 1) ON CONFLICT(chat, user) DO UPDATE SET total = total + 1", chat, user)
      @db.query_one("SELECT total FROM warns WHERE chat = ? AND user = ?", chat, user, as: Int64).to_i
    end

    def clear_warns(chat : String, user : String)
      @db.exec("DELETE FROM warns WHERE chat = ? AND user = ?", chat, user)
      nil
    end

    def close
      @db.close
    end
  end
end
