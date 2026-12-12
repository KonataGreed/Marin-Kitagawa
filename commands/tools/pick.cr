module Bot
  module Commands
    group "Tools" do
      register("pick", "Pick one option", "a, b, c") do |ctx|
        options = ctx.args.join(" ").split(',').map(&.strip).reject(&.empty?)
        choice = Crwa::CR.choose(options)
        if choice
          ctx.reply(choice)
        else
          ctx.reply("Usage: #{ctx.prefix}pick pizza, tacos, sushi")
        end
      end
    end
  end
end
