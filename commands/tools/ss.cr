module Bot
  module Commands
    group "Tools" do
      register("ss", "Screenshot of a web page", "<link>") do |ctx|
        target = ctx.args.join(" ").strip
        if target.empty?
          ctx.reply("Usage: #{ctx.prefix}ss <url>")
        else
          target = "https://#{target}" unless target.matches?(/\Ahttps?:\/\//i)
          if target.matches?(/\s/) || !Crwa::CR.safe_url?(target)
            ctx.reply("That address is not allowed.")
          else
            begin
              ctx.client.send_image_url(ctx.msg.chat, "#{ctx.config.screenshot_url}#{target}", target)
            rescue ex
              ctx.reply("Could not take the screenshot: #{ex.message}")
            end
          end
        end
      end
    end
  end
end
