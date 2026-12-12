module Bot
  module Commands
    group "Stickers" do
      register("s", "Sticker from image or video", "(reply)") do |ctx|
        media = ctx.media
        unless media && (media.kind == :image || media.kind == :video)
          ctx.reply("Send or reply to an image or video with #{ctx.prefix}s")
          next
        end
        path = media.save("tmp")
        sticker = nil
        begin
          sticker = Stickers.build(path, media.kind == :video)
          data = File.open(sticker, &.getb_to_end)
          marked = Crwa::CR.sticker_exif(data, Stickers.pack(ctx.config.bot_name), Stickers.author)
          File.write(sticker, marked)
          ctx.client.send_sticker(ctx.msg.chat, sticker)
        ensure
          File.delete(path) if File.exists?(path)
          sticker.try { |file| File.delete(file) if File.exists?(file) }
        end
      end
    end
  end
end
