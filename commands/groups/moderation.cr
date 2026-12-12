module Bot
  module Commands
    MAX_WARNS = 3

    def self.participants_action(ctx : Context, action : String, done : String)
      people = ctx.victims
      if people.empty?
        ctx.reply("Reply to someone, mention them or type their number.")
        return
      end
      ctx.client.update_participants(ctx.msg.chat, action, people.map(&.jid))
      announce(ctx, done, people.map(&.jid))
    end

    def self.announce(ctx : Context, text : String, jids : Array(String))
      people = jids.map { |jid| ctx.client.mention_jid(jid) }
      tags = people.map { |jid| Crwa::CR.mention(jid) }.join(' ')
      ctx.client.send_mentions(ctx.msg.chat, "#{text}: #{tags}", people)
    end

    group "Admin" do
      register("kick", "Remove a member", "@user", admin_only: true) do |ctx|
        participants_action(ctx, "remove", "Removed")
      end

      register("ban", "Remove and keep out", "@user", admin_only: true) do |ctx|
        ids = ctx.targets
        people = ctx.victims
        if ids.empty? || (people.empty? && !ctx.members_for(ids).empty?)
          ctx.reply("Reply to someone, mention them or type their number.")
          next
        end
        people.each do |p|
          ids += ctx.identities(p.jid)
          ids << Crwa::CR.user(p.phone) unless p.phone.empty?
        end
        ids.uniq.each { |id| ctx.store.ban(ctx.msg.chat, id) }
        ctx.client.kick(ctx.msg.chat, people.map(&.jid)) unless people.empty?
        ctx.reply("Banned.")
      end

      register("unban", "Allow a banned user again", "<number>", admin_only: true) do |ctx|
        removed = ctx.targets.count { |id| ctx.store.unban(ctx.msg.chat, id) }
        ctx.reply(removed > 0 ? "Unbanned." : "That user is not banned.")
      end

      register("promote", "Make someone admin", "@user", admin_only: true) do |ctx|
        participants_action(ctx, "promote", "New admin")
      end

      register("demote", "Remove admin role", "@user", admin_only: true) do |ctx|
        participants_action(ctx, "demote", "No longer admin")
      end

      register("warn", "Warn a member, #{MAX_WARNS} warns removes", "@user", admin_only: true) do |ctx|
        person = ctx.victims.first?
        unless person
          ctx.reply("Reply to someone, mention them or type their number.")
          next
        end
        chat = ctx.msg.chat
        key = Crwa::CR.user(person.jid)
        total = ctx.store.warn(chat, key)
        if total >= MAX_WARNS
          ctx.client.kick(chat, [person.jid])
          ctx.store.clear_warns(chat, key)
          announce(ctx, "Removed after #{MAX_WARNS} warnings", [person.jid])
        else
          announce(ctx, "Warning #{total}/#{MAX_WARNS}", [person.jid])
        end
      end

      register("unwarn", "Clear warnings", "@user", admin_only: true) do |ctx|
        people = ctx.members_for(ctx.targets)
        people.each { |p| ctx.store.clear_warns(ctx.msg.chat, Crwa::CR.user(p.jid)) }
        ctx.reply(people.empty? ? "Reply to someone or mention them." : "Warnings cleared.")
      end

      register("hidetag", "Notify everyone without tags", "<text>", admin_only: true) do |ctx|
        text = ctx.raw_args
        text = ctx.quote.try(&.text) || "" if text.empty?
        if text.empty?
          ctx.reply("Usage: #{ctx.prefix}hidetag <text>")
        else
          people = ctx.client.members(ctx.msg.chat).map { |jid| ctx.client.mention_jid(jid) }
          ctx.client.send_mentions(ctx.msg.chat, text, people)
        end
      end

      register("tagall", "Mention everyone", "<text>", admin_only: true) do |ctx|
        ctx.client.mention_all(ctx.msg.chat, ctx.raw_args)
      end

      register("delete", "Delete the replied message", "(reply)", admin_only: true) do |ctx|
        if quoted = ctx.quote
          ctx.client.delete_message(ctx.msg.chat, quoted.id, quoted.sender)
        else
          ctx.reply("Reply to the message you want to delete.")
        end
      end

      register("link", "Group invite link", admin_only: true) do |ctx|
        ctx.reply(ctx.client.invite_link(ctx.msg.chat))
      end

      register("resetlink", "Create a new invite link", admin_only: true) do |ctx|
        ctx.reply(ctx.client.revoke_invite_link(ctx.msg.chat))
      end

      {"welcome" => "Welcome and goodbye messages", "antilink" => "Delete group invite links"}.each do |feature, about|
        register(feature, about, "on|off", admin_only: true) do |ctx|
          flag = ctx.args[0]?.try { |value| Crwa::CR.parse_bool(value) }
          if flag.nil?
            ctx.reply("Usage: #{ctx.prefix}#{feature} on|off")
          else
            ctx.store.set("#{feature}:#{ctx.msg.chat}", flag.to_s)
            ctx.reply("#{feature.capitalize} is now #{flag ? "on" : "off"}.")
          end
        end
      end
    end
  end
end
