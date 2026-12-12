module Bot
  module Commands
    def self.visible_commands(ctx : Context) : Array({String, Array(CommandInfo)})
      grouped
        .map { |category, list| {category, list.reject { |info| info.name == "help" || (info.owner_only && !ctx.owner?) }} }
        .reject { |_, list| list.empty? }
    end

    def self.send_menu(ctx : Context)
      limit = Crwa::Interactive::MAX_ROWS
      pre = ctx.prefix
      visible = visible_commands(ctx)
      picked = ctx.args[0]?.try(&.downcase)
      found = visible.find { |category, _| category.downcase == picked }

      sections = [] of Crwa::ListSection
      text = String.build do |io|
        io << ctx.config.bot_name << "\nPrefix: " << (ctx.store.get("prefix") || "! .") << "\n"
        if found
          category, list = found
          io << "\n" << category << "\n"
          list.each do |info|
            io << pre << info.name
            io << " " << info.usage unless info.usage.empty?
            io << " - " << info.description << "\n"
          end
          if ctx.owner? && category == "Owner"
            io << "$ <command> - Run a shell command\n"
            io << "=> [quoted] - Show message info\n"
          end
          rows = list.first(limit).map do |info|
            Crwa::ListRow.new("#{pre}#{info.name}", "#{pre}#{info.name}", info.description)
          end
          sections << Crwa::ListSection.new(category, rows)
        else
          io << "\nPick a category from the list or type " << pre << "menu <category>\n\n"
          visible.each { |category, _| io << pre << "menu " << category.downcase << "\n" }
          rows = visible.first(limit).map do |category, list|
            Crwa::ListRow.new("#{pre}menu #{category.downcase}", category, "#{list.size} commands")
          end
          sections << Crwa::ListSection.new("Categories", rows)
        end
      end.strip

      chat = ctx.msg.chat
      context = Bot.fake_context
      jid = ctx.store.get("channel_jid") || ctx.config.channel_jid
      unless jid.empty?
        name = ctx.store.get("channel_name") || ctx.config.channel_name
        name = ctx.config.bot_name if name.empty?
        context = Bot.join(context, Crwa::Cards.channel_context(jid, name))
      end
      path = ctx.store.get("menu_image") || [ctx.config.menu_image, "assets/menu2.jpg"].sample
      image = File.exists?(path) ? path : nil

      begin
        ctx.client.send_menu_list(chat, text, ctx.config.bot_name, "Open", sections, image, context)
      rescue ex
        Log.warn("Menu list failed (#{ex.message}), sending text")
        ctx.client.send_card(chat, text, context)
      end
    end

    group "General" do
      {"menu", "help"}.each do |name|
        register(name, "Show this menu") do |ctx|
          send_menu(ctx)
        end
      end
    end
  end
end
