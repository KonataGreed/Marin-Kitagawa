module Bot
  module Commands
    group "Group" do
      register("admins", "Mention the group admins", "<text>", group_only: true) do |ctx|
        if ctx.msg.group?
          ctx.client.tag_admins(ctx.msg.chat, ctx.args.join(" "))
        else
          ctx.reply("This only works in groups.")
        end
      end
    end
  end
end
