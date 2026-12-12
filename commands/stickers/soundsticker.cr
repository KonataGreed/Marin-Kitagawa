module Bot
  module Commands
    group "Stickers" do
      register("sa", "Sticker with sound from video", "(reply)") do |ctx|
        media = ctx.media
        unless media && media.kind == :video
          ctx.reply("Send or reply to a video with audio using #{ctx.prefix}sa")
          next
        end
        path = media.save("tmp")
        sticker = nil
        begin
          sticker = Stickers.build(path, true)
          ctx.client.send_sound_sticker(ctx.msg.chat, sticker, path, 8,
            Stickers.pack(ctx.config.bot_name), Stickers.author)
        ensure
          File.delete(path) if File.exists?(path)
          sticker.try { |file| File.delete(file) if File.exists?(file) }
        end
      end
    end
  end
end
