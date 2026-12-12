module Bot
  module Commands
    group "General" do
      register("ping", "Check the bot is alive") do |ctx|
        ms = ctx.client.ping_server.total_milliseconds.to_i
        ctx.reply("Pong! #{ms} ms")
      end
    end
  end
end
