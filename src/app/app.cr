module Bot
  def self.prompt(text : String) : String
    print Log.magenta(text)
    STDOUT.flush
    (gets || "").strip
  end

  class Link
    property client : Crwa::Client? = nil
    property state : String = "idle"
    property failures : Int32 = 0
    getter path : String

    def initialize(@path : String)
    end

    def name : String
      File.basename(@path, ".json")
    end

    def number : String
      c = @client
      c ? Crwa::CR.user(c.me) : ""
    end
  end

  class App
    CHECK_EVERY = 45.seconds
    MAX_DOWN    = 6

    getter links = [] of Link

    def initialize(@config : Config, @store : Store)
    end

    def boot
      paths = [@config.session] + Dir.glob(File.join(File.dirname(@config.session), "main*.json")).sort
      paths.uniq.each do |path|
        next unless File.exists?(path)
        link = Link.new(path)
        @links << link
        start(link)
      end
      spawn watch
      login if @links.empty?
    end

    def login
      path = free_path
      puts Log.bold("Connection method")
      puts "  #{Log.cyan("1")} QR"
      puts "  #{Log.cyan("2")} Pairing code"
      pairing = Bot.prompt("> ") == "2"

      puts Log.bold("Device")
      puts "  #{Log.cyan("1")} Chrome #{Log.green("(stable)")}"
      puts "  #{Log.cyan("2")} Android #{Log.yellow("(experimental)")}"
      device = Bot.prompt("> ") == "2" ? "android" : "chrome"

      phone = ""
      if pairing
        phone = Bot.prompt("Phone with country code, digits only: ").gsub(/\D/, "")
        unless (8..15).includes?(phone.size)
          Log.error("That number does not look right. Type new main to try again.")
          return
        end
      end

      @links.reject! do |old|
        next false unless old.path == path
        stop(old)
        true
      end
      link = Link.new(path)
      @links << link
      @store.set("device:#{link.name}", device)
      start(link, pairing, phone)
    end

    def logout(which : String?)
      if @links.empty?
        Log.warn("Nothing to log out, there is no session.")
        return
      end
      link = if which
               @links.find { |l| l.name == which || l.number == which }
             elsif @links.size == 1
               @links.first
             end
      unless link
        @links.each { |l| puts "  #{l.name}  #{l.number.empty? ? "-" : l.number}  #{l.state}" }
        Log.warn("Usage: logout <name or number>")
        return
      end

      client = link.client
      link.client = nil
      link.state = "idle"
      @links.delete(link)
      if client
        begin
          client.logout
        rescue ex
          Log.warn("WhatsApp could not be notified (#{ex.message}), closing locally")
          begin
            client.disconnect
          rescue
          end
        end
      end
      wipe(link.path)
      Log.ok("Session #{link.name} closed.")
      login if @links.empty?
    end

    def shutdown
      @links.each { |link| stop(link) }
    end

    private def stop(link : Link)
      client = link.client
      link.client = nil
      link.state = "idle"
      client.try &.disconnect
    rescue
    end

    private def wipe(path : String)
      Dir.glob("#{path}*").each { |f| File.delete(f) }
    end

    private def free_path : String
      main = @config.session
      return main unless File.exists?(main)
      number = 2
      loop do
        path = File.join(File.dirname(main), "main#{number}.json")
        return path unless File.exists?(path)
        number += 1
      end
    end

    private def watch
      loop do
        sleep CHECK_EVERY
        @links.dup.each { |link| spawn check(link) }
      end
    end

    private def check(link : Link)
      client = link.client
      return unless client && File.exists?(link.path)
      if link.state == "connected"
        begin
          client.ping_server
          link.failures = 0
          return
        rescue
          link.failures += 2
        end
      elsif link.state == "reconnecting"
        link.failures += 1
      else
        return
      end
      return if link.failures < MAX_DOWN || link.client != client
      Log.warn("#{link.name} stopped responding, restarting its connection")
      stop(link)
      start(link)
    end

    private def start(link : Link, pairing : Bool = false, phone : String = "")
      client = Crwa::Client.new(link.path)
      link.client = client
      link.state = "connecting"
      link.failures = 0
      device = @store.get("device:#{link.name}") || @store.get("device") || "chrome"
      client.browser = device == "android" ? Crwa::Browsers::ANDROID_PHONE : Crwa::Browsers::CHROME
      client.on_qr { |qr| Crwa::QR.print(qr) }

      if pairing
        client.pair_phone(phone)
        client.on_pairing_code do |code|
          puts
          puts "  #{Log.gray("pairing code")}  #{Log.bold(Log.green(code))}"
          puts
          Log.info("WhatsApp > Linked devices > Link with phone number, then enter the code")
        end
      end

      client.on_connected do
        next unless link.client == client
        link.state = "connected"
        link.failures = 0
        Log.ok("#{@config.bot_name} connected as #{link.number} (#{link.name})")
        spawn link_owner_lids(client)
      end

      client.on_disconnect do |reason|
        next unless link.client == client
        link.state = "reconnecting"
        Log.warn("#{link.name} disconnected: #{reason}")
      end

      client.on_logged_out do
        next unless link.client == client
        link.client = nil
        link.state = "idle"
        @links.delete(link)
        wipe(link.path)
        Log.error("#{link.name} was logged out from the phone. Type new main to link a number.")
      end

      client.on_group_event { |event| spawn group_event(client, event) }
      client.on_error { |ex| Log.error(ex.message || ex.class.name) }

      client.reject_calls = @store.flag("reject_calls", @config.reject_calls)
      client.on_call do |call|
        next unless call.offer?
        kind = call.video ? "video" : "voice"
        Log.info("Incoming #{kind} call from #{Crwa::CR.phone(call.from)}#{client.reject_calls ? ", rejected" : ""}")
      end

      client.on_message do |msg|
        old = msg.age > 90.seconds
        spawn show(client, msg, old)
        next if old
        spawn moderate(client, msg)
        spawn Commands.handle(client, @store, @config, msg)
      end

      spawn do
        client.connect
      rescue ex
        Log.error("Connection error: #{ex.message}")
        link.state = "reconnecting" if link.client == client
      end
    end

    private def prefix : String
      @store.get("prefix") || @config.prefix
    end
  end
end
