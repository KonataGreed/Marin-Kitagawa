module Bot
  class App
    private def group_event(client : Crwa::Client, event : Crwa::GroupEvent)
      return unless event.action == "add" || event.action == "remove"
      chat = event.group
      client.refresh_group(chat)
      people = event.participants

      if event.action == "add"
        banned = people.select do |jid|
          ids = [Crwa::CR.user(jid), Crwa::CR.user(client.mention_jid(jid))]
          ids.any? { |id| @store.banned?(chat, id) }
        end
        unless banned.empty?
          client.kick(chat, banned)
          people -= banned
        end
      end

      return if people.empty? || !@store.flag("welcome:#{chat}")
      mentions = people.map { |jid| client.mention_jid(jid) }
      tags = mentions.map { |jid| Crwa::CR.mention(jid) }.join(' ')
      text = event.action == "add" ? "Welcome #{tags}! #{@config.bot_name} is happy to have you here." : "Bye #{tags}, take care!"
      client.send_mentions(chat, text, mentions)
    rescue ex
      Log.error("Group event failed: #{ex.message}")
    end

    private def moderate(client : Crwa::Client, msg : Crwa::Message)
      return unless msg.group? && !msg.from_me?
      return unless @store.flag("antilink:#{msg.chat}")
      return unless msg.text.includes?("chat.whatsapp.com/")
      ctx = Context.new(client, @store, @config, msg, "", [] of String, prefix)
      return if ctx.admin?
      client.delete_message(msg.chat, msg.id, msg.sender)
    rescue ex
      Log.error("Antilink failed: #{ex.message}")
    end
  end
end
