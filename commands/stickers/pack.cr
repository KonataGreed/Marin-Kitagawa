module Bot
  module Stickers
    MAX_BYTES = 500_000
    SIZE      = "scale=512:512:force_original_aspect_ratio=decrease"
    PAD       = "format=rgba,pad=512:512:-1:-1:color=0x00000000"
    PROFILES  = [{15, 60, 8}, {12, 45, 8}, {10, 35, 8}, {10, 25, 6}, {8, 15, 5}]

    def self.pack(name : String) : String
      "✦ #{name} ✦"
    end

    def self.author : String
      "୨୧ Official bot ୨୧"
    end

    def self.build(input : String, moving : Bool) : String
      target = File.tempname("marin_sticker", ".webp")
      unless moving
        Crwa::CR.ffmpeg(["-i", input, "-frames:v", "1", "-vf", "#{SIZE},#{PAD}",
                         "-c:v", "libwebp", "-q:v", "75", target])
        return target
      end

      PROFILES.each do |(fps, quality, seconds)|
        Crwa::CR.ffmpeg(["-i", input, "-t", seconds.to_s, "-vf", "fps=#{fps},#{SIZE},#{PAD}",
                         "-c:v", "libwebp_anim", "-loop", "0", "-an", "-q:v", quality.to_s,
                         "-compression_level", "4", target])
        break if File.size(target) <= MAX_BYTES
      end
      target
    end
  end
end
