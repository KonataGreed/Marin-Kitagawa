module Bot
  module Commands
    def self.first_about(client : Crwa::Client, ids : Array(String)) : String?
      ids.each do |id|
        begin
          text = client.about(id)
          return text if text && !text.empty?
        rescue
        end
      end
      nil
    end

    def self.first_picture(client : Crwa::Client, ids : Array(String)) : String?
      ids.each do |id|
        url = client.profile_picture(id, true)
        return url if url
      end
      nil
    end

    group "General" do
      register("profile", "Show a profile", "[@user]") do |ctx|
        client = ctx.client
        jid = ctx.target_jid
        phone = client.phone_for(jid)
        ids = [phone, jid].compact.uniq

        data = {} of String => String
        data["Number"] = phone ? "+#{Crwa::CR.user(phone)}" : "hidden"
        first_about(client, ids).try { |text| data["About"] = text }

        if ctx.msg.group?
          begin
            info = client.group_info(ctx.msg.chat)
            if ids.any? { |id| info.member?(id) }
              data["Role"] = ids.any? { |id| info.admin?(id) } ? "admin" : "member"
            end
          rescue
          end
        end
        caption = Crwa::CR.pairs(data)

        picture = first_picture(client, ids)
        if picture
          begin
            client.send_image_url(ctx.msg.chat, picture, caption)
            next
          rescue ex
            Log.warn("Profile picture failed (#{ex.message})")
          end
        end
        ctx.reply(caption)
      end
    end
  end
end
