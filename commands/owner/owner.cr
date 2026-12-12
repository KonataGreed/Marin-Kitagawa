module Bot
  module Commands
    group "Owner" do
      register("addowner", "Add a bot owner", "@user", owner_only: true) do |ctx|
        list = ctx.targets
        if list.empty?
          ctx.reply("Usage: #{ctx.prefix}addowner <number>, or reply to someone, or mention them")
        else
          list.each { |id| ctx.store.add_owner(id) }
          ctx.reply("Owner added: #{list.first}")
        end
      end

      register("delowner", "Remove a bot owner", "@user", owner_only: true) do |ctx|
        list = ctx.targets
        if list.empty?
          ctx.reply("Usage: #{ctx.prefix}delowner <number>, or reply to someone, or mention them")
        elsif list.none? { |id| ctx.store.owner?(id) }
          ctx.reply("#{list.first} is not an owner.")
        else
          list.each { |id| ctx.store.remove_owner(id) }
          ctx.reply("Owner removed: #{list.first}")
        end
      end
    end
  end
end
