module Bot

  def self.prefix_for(text : String) : String
    text.starts_with?('.') ? "." : "!"
  end

  module Commands
    COOLDOWN = Crwa::CR.cooldown(2.seconds)

    def self.handle(client : Crwa::Client, store : Store, config : Config, msg : Crwa::Message)
      prefix = store.get("prefix") || Bot.prefix_for(msg.button || msg.text)
      return if owner_tools(client, store, config, msg, prefix)
      parsed = Crwa::CR.parse_command(msg.button || msg.text, prefix)
      return unless parsed
      name, args = parsed

      ctx = Context.new(client, store, config, msg, name, args, prefix)
      unless REGISTRY.has_key?(name)
        suggest(ctx)
        return
      end
      return unless ctx.allowed?
      return unless ctx.owner? || COOLDOWN.ready?(msg.sender)
      info = REGISTRY[name]
      if info.group_only && !msg.group?
        ctx.reply("This command only works in groups.")
        return
      end
      if info.admin_only
        client.refresh_group(msg.chat)
        unless ctx.admin?
          ctx.reply("Only group admins can use this.")
          return
        end
        unless client.bot_admin?(msg.chat)
          ctx.reply("Make #{config.bot_name} an admin first.")
          return
        end
      end
      run(ctx)
    rescue ex
      Log.error("Command failed: #{ex.message}")
      begin
        client.reply(msg, "Error: #{ex.message}")
      rescue
      end
    end

    def self.owner_tools(client : Crwa::Client, store : Store, config : Config,
                         msg : Crwa::Message, prefix : String) : Bool
      text = msg.text.strip
      found = text.match(/\A(\$|={1,2}>)(?:\s+(.*))?\z/m)
      return false unless found
      ctx = Context.new(client, store, config, msg, "", [] of String, prefix)
      return true unless ctx.owner?
      input = found[2]? || ""
      if found[1] == "$"
        return true if input.empty?
        Log.warn("Shell from #{Crwa::CR.phone(msg.sender)}: #{input}")
        client.send_long(msg.chat, Shell.run(input))
      else
        client.send_long(msg.chat, Inspector.dump(ctx, input))
      end
      true
    end

    def self.suggest(ctx : Context)
      return if ctx.name.size < 3
      near = Crwa::CR.closest(ctx.name, REGISTRY.keys) || return
      return unless ctx.allowed?
      return unless COOLDOWN.ready?(ctx.msg.sender)
      ctx.reply("Did you mean #{ctx.prefix}#{near}?")
    end

    def self.run(ctx : Context)
      REGISTRY[ctx.name]?.try &.handler.call(ctx)
    end
  end
end
