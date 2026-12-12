require "crwa"
require "../db/store"
require "./core/config"
require "./core/fake"
require "./core/recovery"
require "./console/colors"
require "./core/registry"
require "./core/context"
require "./core/dispatch"
require "./core/shell"
require "../commands/**"
require "./app/app"
require "./app/owners"
require "./app/groups"
require "./app/messages"
require "./console/console"

config = begin
  Bot::Config.load("config.json")
rescue ex
  abort "config.json: #{ex.message}"
end

unless Bot::MODES.includes?(config.mode)
  Bot::Log.warn("Unknown mode #{config.mode.inspect} in config.json, using public")
  config.mode = "public"
end

store = Bot::Store.new(config.db)
config.owners.each { |number| store.add_owner(number.gsub(/\D/, "")) }

config.bot_name = store.get("bot_name") || config.bot_name
Bot.fake_name = config.bot_name

app = Bot::App.new(config, store)
console = Bot::Console.new(app, config, store)

{Signal::INT, Signal::TERM}.each do |sig|
  sig.trap do
    Bot::Log.info("Shutting down")
    app.shutdown
    exit(0)
  end
end

console.banner

latest = begin
  Crwa.check_update
rescue
  nil
end
if latest
  Bot::Log.warn("crwa #{latest} is out (installed #{Crwa::VERSION}). Run: bash run.sh update")
end

app.boot
console.run
