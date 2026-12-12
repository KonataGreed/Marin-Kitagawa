require "json"

module Bot
  module Shell
    LIMIT   = 12000
    TIMEOUT = 60

    def self.run(command : String) : String
      reader, writer = IO.pipe
      process = Process.new("timeout", [TIMEOUT.to_s, "sh", "-c", "ls() { command ls -p \"$@\"; }\n#{command}"],
        input: Process::Redirect::Close, output: writer, error: writer)
      writer.close
      output = reader.gets_to_end.scrub.gsub(/\e\[[0-9;?]*[A-Za-z]/, "").strip
      reader.close
      status = process.wait
      output = "#{output}\nStopped after #{TIMEOUT} seconds.".strip if status.normal_exit? && status.exit_code == 124
      return status.success? ? "Done, no output." : "Failed, no output." if output.empty?
      output.size > LIMIT ? "#{output[0, LIMIT]}\n[cut]" : output
    end
  end

  module Inspector
    def self.dump(ctx : Context, query : String) : String
      key = query.strip.downcase.lchop("m.")
      key = ctx.quote ? "quoted" : "msg" if key.empty?
      case key
      when "m", "msg"  then message(ctx)
      when "quoted"    then quoted(ctx)
      when "media"     then media(ctx)
      when "chat"      then ctx.msg.chat
      when "sender"    then ctx.msg.sender
      when "me"        then ctx.client.me
      when "group"     then group(ctx)
      else
        "Usage: => msg | quoted | media | chat | sender | me | group"
      end
    end

    private def self.message(ctx : Context) : String
      msg = ctx.msg
      JSON.build(indent: "  ") do |json|
        json.object do
          json.field "id", msg.id
          json.field "chat", msg.chat
          json.field "sender", msg.sender
          json.field "fromMe", msg.from_me?
          json.field "isGroup", msg.group?
          json.field "type", msg.kind.to_s
          json.field "time", msg.time.to_s
          json.field "text", msg.text
          json.field "hasMedia", msg.media?
          json.field "quotedId", ctx.quote.try(&.id)
        end
      end
    end

    private def self.quoted(ctx : Context) : String
      quote = ctx.quote
      return "Reply to a message first." unless quote
      JSON.build(indent: "  ") do |json|
        json.object do
          json.field "id", quote.id
          json.field "sender", quote.sender
          json.field "number", quote.number
          json.field "text", quote.text
          json.field "mediaType", quote.media.try(&.kind.to_s)
          json.field "mimetype", quote.media.try(&.mimetype)
          json.field "filename", quote.media.try(&.filename)
        end
      end
    end

    private def self.media(ctx : Context) : String
      media = ctx.media
      return "No media here." unless media
      JSON.build(indent: "  ") do |json|
        json.object do
          json.field "type", media.kind.to_s
          json.field "mimetype", media.mimetype
          json.field "filename", media.filename
          json.field "path", media.path
          json.field "url", media.url
          json.field "voice", media.voice?
          json.field "gif", media.gif?
          json.field "animated", media.animated?
        end
      end
    end

    private def self.group(ctx : Context) : String
      return "This only works in groups." unless ctx.msg.group?
      info = ctx.client.refresh_group(ctx.msg.chat)
      JSON.build(indent: "  ") do |json|
        json.object do
          json.field "jid", info.jid
          json.field "subject", info.subject
          json.field "owner", info.owner
          json.field "members", info.size
          json.field "admins", info.admins.map(&.jid)
          json.field "closed", info.announce
          json.field "locked", info.locked
        end
      end
    end
  end
end
