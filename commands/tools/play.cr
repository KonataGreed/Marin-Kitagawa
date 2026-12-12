require "uri"
require "http/client"

module Bot
  module Play
    MAX_SECONDS = 900

    @@busy = false

    def self.busy? : Bool
      @@busy
    end

    def self.busy=(value : Bool)
      @@busy = value
    end

    def self.available? : Bool
      !Process.find_executable("yt-dlp").nil?
    end

    def self.link?(text : String) : Bool
      text.matches?(/\Ahttps?:\/\//i)
    end

    def self.youtube?(text : String) : Bool
      host = (URI.parse(text).host || return false).downcase
      host == "youtu.be" || host == "youtube.com" || host.ends_with?(".youtube.com")
    rescue
      false
    end

    def self.download(query : String) : {String, String, String, String}
      id = Random::Secure.hex(6)
      path = "tmp/play-#{id}.mp3"
      target = link?(query) ? query : "ytsearch1:#{query}"
      stdout = IO::Memory.new
      stderr = IO::Memory.new
      status = Process.run("yt-dlp", [
        "--no-playlist", "--no-warnings", "-x", "--audio-format", "mp3", "--audio-quality", "5",
        "--max-filesize", "25M", "--match-filter", "duration<=#{MAX_SECONDS}",
        "--print", "title", "--print", "webpage_url", "--print", "id", "--no-simulate", "-o", "tmp/play-#{id}.%(ext)s", target,
      ], output: stdout, error: stderr)

      unless status.success? && File.exists?(path)
        File.delete(path) if File.exists?(path)
        reason = stderr.to_s.strip.lines.last? || "not found, longer than #{MAX_SECONDS // 60} min or bigger than 25 MB"
        raise Crwa::CR.truncate(reason, 120)
      end
      lines = stdout.to_s.strip.lines
      {path, lines[0]? || "audio", lines[1]? || "", lines[2]? || ""}
    end

    def self.thumbnail(video : String) : String?
      return nil unless video.matches?(/\A[\w-]{6,20}\z/)
      response = HTTP::Client.get("https://i.ytimg.com/vi/#{video}/mqdefault.jpg")
      return nil unless response.success?
      path = "tmp/thumb-#{video}.jpg"
      File.write(path, response.body)
      path
    rescue
      nil
    end
  end

  module Commands
    def self.send_preview(ctx : Context, title : String, url : String, video : String)
      return ctx.reply(title) if url.empty?
      thumb = Play.thumbnail(video)
      begin
        bytes = thumb.try { |path| File.open(path, &.getb_to_end) }
        preview = Crwa::Rich.link_preview("#{title}\n#{url}", url, title, ctx.config.bot_name, bytes, Bot.fake_context)
        ctx.client.send_message(ctx.msg.chat, preview)
      rescue ex
        Log.warn("Link preview failed (#{ex.message})")
        ctx.reply("#{title}\n#{url}")
      ensure
        File.delete(thumb) if thumb && File.exists?(thumb)
      end
    end

    group "Tools" do
      register("play", "Audio from YouTube", "<name or link>") do |ctx|
        query = ctx.args.join(" ").strip
        if query.empty?
          ctx.reply("Usage: #{ctx.prefix}play <youtube link or search>")
        elsif Play.link?(query) && !Play.youtube?(query)
          ctx.reply("Only YouTube links are supported.")
        elsif !Play.available?
          ctx.reply("yt-dlp is not installed on the bot host.")
        elsif Play.busy?
          ctx.reply("Another audio is being prepared, try again in a moment.")
        else
          Play.busy = true
          begin
            path, title, url, video = Play.download(query)
            begin
              send_preview(ctx, title, url, video)
              ctx.client.send_audio(ctx.msg.chat, path)
            ensure
              File.delete(path) if File.exists?(path)
            end
          rescue ex
            ctx.reply("Could not get that audio: #{ex.message}")
          ensure
            Play.busy = false
          end
        end
      end
    end
  end
end
