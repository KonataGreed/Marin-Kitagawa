module Bot
  FAKE_SENDER = "0@s.whatsapp.net"

  class_property fake_name : String = "Marin Kitagawa"

  def self.fake_context(mentions : Array(String) = [] of String) : Bytes
    quote = Crwa::Cards.quote_context(Crwa::CR.message_id, FAKE_SENDER, fake_name)
    return quote if mentions.empty?
    extra = Crwa::ArmBuilder.new
    mentions.each { |jid| extra.string_field(15, jid.includes?('@') ? jid : Crwa::CR.jid(jid)) }
    join(quote, extra.to_slice)
  end

  def self.join(first : Bytes, second : Bytes) : Bytes
    io = IO::Memory.new
    io.write(first)
    io.write(second)
    io.to_slice
  end
end

module Crwa
  class Client
    def send_text(to : String, text : String) : String
      send_card(to, text, Bot.fake_context)
    end

    def send_mentions(to : String, text : String, mentions : Array(String)) : String
      send_card(to, text, Bot.fake_context(mentions))
    end
  end
end
