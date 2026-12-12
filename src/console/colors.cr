module Bot
  module Log
    ENABLED = ENV["NO_COLOR"]?.nil?
    LIVE    = STDOUT.tty?

    @@prompt = ""

    def self.prompt=(value : String)
      @@prompt = value
    end

    private def self.paint(code : String, text : String) : String
      ENABLED ? "\e[#{code}m#{text}\e[0m" : text
    end

    def self.red(t : String);     paint("1;31", t); end
    def self.green(t : String);   paint("1;32", t); end
    def self.yellow(t : String);  paint("1;33", t); end
    def self.blue(t : String);    paint("1;34", t); end
    def self.magenta(t : String); paint("1;35", t); end
    def self.cyan(t : String);    paint("1;36", t); end
    def self.gray(t : String);    paint("39", t); end
    def self.bold(t : String);    paint("1", t); end

    def self.stamp : String
      gray(Time.local.to_s("%H:%M:%S"))
    end

    def self.line(text : String)
      if LIVE && !@@prompt.empty?
        print "\r\e[2K", text, "\n", @@prompt
      else
        puts text
      end
      STDOUT.flush
    end

    def self.info(t : String);  line "#{stamp} #{cyan("info")} #{t}"; end
    def self.ok(t : String);    line "#{stamp} #{green("ok")} #{green(t)}"; end
    def self.warn(t : String);  line "#{stamp} #{yellow("warn")} #{yellow(t)}"; end
    def self.error(t : String); line "#{stamp} #{red("error")} #{red(t)}"; end
  end
end
