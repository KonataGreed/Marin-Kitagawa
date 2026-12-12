module Bot
  module Commands
    group "Group" do
      register("random", "Mention a random member", group_only: true) do |ctx|
        unless ctx.msg.group?
          ctx.reply("This only works in groups.")
          next
        end
        jid = ctx.client.random_member(ctx.msg.chat)
        if jid
          person = ctx.client.mention_jid(jid)
          ctx.client.send_mentions(ctx.msg.chat, "Chosen: #{Crwa::CR.mention(person)}", [person])
        else
          ctx.reply("There is nobody to pick.")
        end
      end
    end
  end
end
