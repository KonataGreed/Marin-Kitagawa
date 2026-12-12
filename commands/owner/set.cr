module Bot
  module Commands
    def self.set_menu(ctx : Context)
      media = ctx.media
      unless media && media.kind == :image
        ctx.reply("Send or reply to an image with #{ctx.prefix}set menu")
        return
      end
      tmp = media.save("tmp")
      begin
        dest = "assets/menu#{File.extname(tmp)}"
        Dir.mkdir_p("assets")
        File.copy(tmp, dest)
        ctx.store.set("menu_image", dest)
      ensure
        File.delete(tmp) if File.exists?(tmp)
      end
      ctx.reply("Menu image saved.")
    end

    def self.set_channel(ctx : Context)
      value = ctx.args[1]? || ""
      if value.ends_with?("@newsletter")
        ctx.store.set("channel_jid", value)
        name = ctx.args[2..].join(" ")
        ctx.store.set("channel_name", name) unless name.empty?
        ctx.reply("Channel saved.")
      elsif value.empty? || value.includes?('@')
        ctx.reply("Usage: #{ctx.prefix}set channel <jid> [name]\nOr: #{ctx.prefix}set channel <name>")
      else
        set_channel_name(ctx)
      end
    end

    def self.set_channel_name(ctx : Context)
      name = ctx.args[1..].join(" ")
      jid = ctx.store.get("channel_jid") || ctx.config.channel_jid
      if jid.empty?
        ctx.reply("Set the channel jid first: #{ctx.prefix}set channel <jid>")
      elsif name.empty?
        ctx.reply("Usage: #{ctx.prefix}set namec <channel name>")
      else
        ctx.store.set("channel_name", name)
        ctx.reply("Channel name is now #{name}.")
      end
    end

    def self.set_name(ctx : Context)
      name = ctx.args[1..].join(" ")
      if name.empty? || name.size > 40
        ctx.reply("Usage: #{ctx.prefix}set name <bot name> (40 characters at most)")
        return
      end
      ctx.store.set("bot_name", name)
      ctx.config.bot_name = name
      Bot.fake_name = name
      ctx.reply("Bot name is now #{name}.")
    end

    group "Owner" do
      register("set", "Change channel, name or menu image", "channel|namec|name|menu", owner_only: true) do |ctx|
        case ctx.args[0]?.try(&.downcase)
        when "channel" then set_channel(ctx)
        when "namec", "namechannel" then set_channel_name(ctx)
        when "name"    then set_name(ctx)
        when "menu"    then set_menu(ctx)
        else
          jid = ctx.store.get("channel_jid") || ctx.config.channel_jid
          pre = ctx.prefix
          ctx.reply("#{pre}set channel <jid> [name]\n#{pre}set namec <channel name>\n#{pre}set name <bot name>\n#{pre}set menu (with an image)\n\nName: #{ctx.config.bot_name}\nChannel: #{jid.empty? ? "none" : jid}")
        end
      end
    end
  end
end
