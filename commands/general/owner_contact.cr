module Bot
  module Commands
    group "General" do
      register("owner", "Get the owner contact") do |ctx|
        number = ctx.config.owners.first? || Crwa::CR.user(ctx.client.me)
        ctx.client.send_contact(ctx.msg.chat, "#{ctx.config.bot_name} owner", number)
      end
    end
  end
end
