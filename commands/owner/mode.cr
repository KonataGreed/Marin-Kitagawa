module Bot
  module Commands
    group "Owner" do
      register("mode", "Who can use the bot", "owner|public|group", owner_only: true) do |ctx|
        value = ctx.args[0]?.try(&.downcase)
        if value.nil?
          ctx.reply("Mode: #{ctx.mode}")
        elsif MODES.includes?(value)
          ctx.store.set("mode", value)
          ctx.reply("Mode set to #{value}")
        else
          ctx.reply("Usage: #{ctx.prefix}mode owner|public|group")
        end
      end
    end
  end
end
