module Bot
  module Commands
    group "Group" do
      register("group", "Group info, admins can open or close", "[open|close]", group_only: true) do |ctx|
        action = ctx.args[0]?.try(&.downcase)
        if action == "open" || action == "close"
          ctx.client.refresh_group(ctx.msg.chat)
          if !ctx.admin?
            ctx.reply("Only group admins can use this.")
          elsif !ctx.client.bot_admin?(ctx.msg.chat)
            ctx.reply("Make #{ctx.config.bot_name} an admin first.")
          else
            ctx.client.set_announce(ctx.msg.chat, action == "close")
            ctx.reply(action == "close" ? "Group closed. Only admins can write." : "Group open. Everyone can write.")
          end
          next
        end

        client = ctx.client
        chat = ctx.msg.chat
        info = client.group_info(chat)

        data = {"Subject" => info.subject, "Members" => info.size.to_s, "Admins" => info.admins.size.to_s}
        unless info.owner.empty?
          owner = client.phone_for(info.owner)
          data["Owner"] = "+#{Crwa::CR.user(owner)}" if owner
        end
        info.created.try { |time| data["Created"] = Crwa::CR.stamp(time, "%Y-%m-%d") }
        data["Description"] = Crwa::CR.truncate(info.description, 200) unless info.description.empty?
        data["Messages"] = "only admins" if info.announce
        data["Settings"] = "only admins edit" if info.locked
        data["Disappearing"] = Crwa::CR.human_duration(info.ephemeral.seconds) if info.ephemeral > 0
        data["Join approval"] = "on" if info.join_approval
        caption = Crwa::CR.pairs(data)

        picture = client.profile_picture(chat, true)
        if picture
          begin
            client.send_image_url(chat, picture, caption)
            next
          rescue ex
            Log.warn("Group picture failed (#{ex.message})")
          end
        end
        ctx.reply(caption)
      end
    end
  end
end
