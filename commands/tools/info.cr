module Bot
  module Commands
    group "Tools" do
      register("info", "Bot name, prefix, mode, uptime and versions") do |ctx|
        lines = [
          ctx.config.bot_name,
          "prefix   #{ctx.store.get("prefix") || "! ."}",
          "mode     #{ctx.mode}",
          "uptime   #{Crwa::CR.human_duration(ctx.client.uptime)}",
          "commands #{REGISTRY.size}",
          "crwa     #{Crwa::VERSION}",
          "crystal  #{Crystal::VERSION}",
        ]
        ctx.reply(lines.join("\n"))
      end
    end
  end
end
