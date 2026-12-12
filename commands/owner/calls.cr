module Bot
  module Commands
    group "Owner" do
      register("calls", "Reject incoming calls", "on|off", owner_only: true) do |ctx|
        value = ctx.args[0]?
        if value.nil?
          state = ctx.store.flag("reject_calls", ctx.config.reject_calls) ? "rejected" : "allowed"
          ctx.reply("Incoming calls: #{state}")
        else
          flag = Crwa::CR.parse_bool(value)
          if flag.nil?
            ctx.reply("Usage: #{ctx.prefix}calls on|off")
          else
            ctx.store.set("reject_calls", flag.to_s)
            ctx.client.reject_calls = flag
            ctx.reply("Incoming calls are now #{flag ? "rejected" : "allowed"}")
          end
        end
      end
    end
  end
end
