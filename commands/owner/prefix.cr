module Bot
  module Commands
    group "Owner" do
      register("prefixset", "Change the prefix", "<new>", owner_only: true) do |ctx|
        value = ctx.args[0]?
        if value && value.size <= 5
          ctx.store.set("prefix", value)
          ctx.reply("Prefix set to #{value}")
        else
          ctx.reply("Usage: #{ctx.prefix}prefixset <prefix> (5 characters at most)")
        end
      end
    end
  end
end
