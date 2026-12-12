require "json"

module Bot
  class Config
    include JSON::Serializable

    property bot_name : String = "Marin Kitagawa"
    property prefix : String = "cr!"
    property mode : String = "public"
    property owners : Array(String) = [] of String
    property channel_jid : String = ""
    property channel_name : String = ""
    property reject_calls : Bool = false
    property screenshot_url : String = "https://image.thum.io/get/width/1280/crop/800/noanimate/"

    property menu_image : String = "assets/menu.jpg"
    property session : String = "session/session.json"
    property db : String = "db/bot.db"

    def self.load(path : String) : Config
      from_json(File.read(path))
    end
  end
end
