module Bot
  class App
    private def show(client : Crwa::Client, msg : Crwa::Message, old : Bool)
      group = nil
      if msg.group?
        begin
          group = client.group_info(msg.chat)
        rescue
        end
      end

      where = if group
                Log.blue("[#{Crwa::CR.truncate(group.subject, 24)}]")
              elsif msg.group?
                Log.blue("[group]")
              elsif msg.chat.ends_with?("@newsletter")
                Log.blue("[channel]")
              else
                Log.green("[private]")
              end

      body = msg.button ? "button: #{msg.button}" : msg.text.gsub(/\s+/, " ").strip
      kind = msg.kind.to_s
      kind = msg.media.try(&.kind.to_s) || kind
      body = "<#{kind}> #{body}".strip unless kind == "text"
      body = Crwa::CR.truncate(body, 120)
      body = Log.cyan(body) if msg.text.starts_with?(@store.get("prefix") || Bot.prefix_for(msg.text))
      mark = old ? Log.gray(" (old, ignored)") : ""

      Log.line "#{Log.stamp} #{where} #{Log.yellow(who(client, msg))}: #{body}#{mark}"
    rescue ex
      Log.error("Could not show a message: #{ex.message}")
    end

    private def who(client : Crwa::Client, msg : Crwa::Message) : String
      return "me" if msg.from_me?
      phone = client.phone_for(msg.sender)
      name = client.name_for(msg.sender)
      name = client.name_for(phone) if phone && (name.nil? || name.empty?)
      number = phone ? "+#{Crwa::CR.user(phone)}" : "hidden number"
      name && !name.empty? ? "#{name} (#{number})" : number
    end
  end
end
