module Bot
  class Console
    PROMPT   = "#{Log.magenta(">")} "
    COMMANDS = "set name <name> | set channel <jid or name> | new main | logout | exit"

    def initialize(@app : App, @config : Config, @store : Store)
    end

    def banner
      puts
      puts "  #{Log.bold(Log.magenta(@config.bot_name))}  #{Log.gray("crwa #{Crwa::VERSION} | crystal #{Crystal::VERSION}")}"
      puts "  #{commands}"
      puts
    end

    def run
      loop do
        if Log::LIVE
          Log.prompt = PROMPT
          print PROMPT
          STDOUT.flush
        end
        line = gets
        Log.prompt = ""
        break unless line
        handle(line.strip)
      end
      Log.info("No console input, staying up in the background")
      sleep
    end

    private def handle(line : String)
      return if line.empty?
      parts = line.split(/\s+/, 3)
      second = parts[1]?.try(&.downcase)
      value = parts[2]? || ""

      case parts[0].downcase
      when "set"
        case second
        when "name"    then set_name(value)
        when "channel" then set_channel(value)
        else                usage
        end
      when "new"
        second == "main" ? @app.login : usage
      when "logout"
        @app.logout(parts[1]?)
      when "exit"
        Log.info("Stopping")
        @app.shutdown
        exit(0)
      else
        usage
      end
    rescue ex
      Log.error(ex.message || ex.class.name)
    end

    private def usage
      puts "  #{commands}"
    end

    private def commands : String
      COMMANDS.split(" | ").map { |item| Log.cyan(item) }.join(" | ")
    end

    private def set_name(name : String)
      if name.empty? || name.size > 40
        Log.warn("Usage: set name <bot name> (40 characters at most)")
        return
      end
      @store.set("bot_name", name)
      @config.bot_name = name
      Bot.fake_name = name
      Log.ok("Bot name is now #{name}")
    end

    private def set_channel(value : String)
      jid = @store.get("channel_jid") || @config.channel_jid
      if value.ends_with?("@newsletter") && !value.includes?(' ')
        @store.set("channel_jid", value)
        Log.ok("Channel saved")
      elsif value.empty? || value.includes?('@')
        Log.warn("Usage: set channel <jid or name>")
      elsif jid.empty?
        Log.warn("Set the channel jid first: set channel <jid>")
      else
        @store.set("channel_name", value)
        Log.ok("Channel name is now #{value}")
      end
    end
  end
end
