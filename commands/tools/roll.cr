module Bot
  module Commands
    group "Tools" do
      register("roll", "Roll dice", "2d6+1") do |ctx|
        result = Crwa::CR.roll(ctx.args.join)
        if result
          ctx.reply("Result: #{result}")
        else
          ctx.reply("Usage: #{ctx.prefix}roll 2d6+1")
        end
      end
    end
  end
end
