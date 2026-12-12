module Bot
  MODES = %w(owner public group)

  class Context
    getter client : Crwa::Client
    getter store : Store
    getter config : Config
    getter msg : Crwa::Message
    getter name : String
    getter args : Array(String)
    getter prefix : String

    @owner : Bool? = nil

    def initialize(@client : Crwa::Client, @store : Store, @config : Config,
                   @msg : Crwa::Message, @name : String, @args : Array(String), @prefix : String)
    end

    def reply(text : String) : String
      @client.reply(@msg, text)
    end

    def mode : String
      @store.get("mode") || @config.mode
    end

    def quote : Crwa::Quote?
      @msg.quoted
    end

    def media : Crwa::Media?
      @msg.media || quote.try(&.media)
    end

    def identities(jid : String, fetch : Bool = false) : Array(String)
      list = [Crwa::CR.user(jid)]
      begin
        if Crwa::CR.lid?(jid)
          @client.phone_for(jid).try { |pn| list << Crwa::CR.user(pn) }
        elsif fetch
          @client.lid_for(jid).try { |lid| list << Crwa::CR.user(lid) }
        end
      rescue
      end
      list.reject(&.empty?).uniq
    end

    def targets : Array(String)
      digits = (@args[0]? || "").gsub(/\D/, "")
      return identities(digits, true) if digits.size >= 8
      if q = quote
        return identities(q.sender, true) unless q.sender.empty?
      end
      @msg.mentioned_jids.flat_map { |jid| identities(jid, true) }.uniq
    end

    def admin? : Bool
      return true if owner?
      group = @client.group_info(@msg.chat)
      identities(@msg.sender, true).any? { |id| group.admins.any? { |p| matches?(p, id) } }
    end

    def members_for(ids : Array(String)) : Array(Crwa::Participant)
      @client.group_info(@msg.chat).participants.select do |p|
        ids.any? { |id| matches?(p, id) }
      end
    end

    def victims : Array(Crwa::Participant)
      mine = identities(@client.me, true)
      group = @client.group_info(@msg.chat)
      members_for(targets).reject do |p|
        group.owner?(p.jid) || mine.any? { |id| matches?(p, id) }
      end
    end

    def raw_args : String
      body = @msg.text.lchop(@prefix).lstrip
      body.sub(/\A\S+/, "").strip
    end

    private def matches?(p : Crwa::Participant, id : String) : Bool
      Crwa::CR.user(p.jid) == id || (!p.phone.empty? && Crwa::CR.user(p.phone) == id)
    end

    def target_jid : String
      if jid = @msg.mentioned_jids.first?
        return resolve(Crwa::CR.user(jid))
      end
      if q = quote
        return q.sender unless q.sender.empty?
      end
      digits = (@args[0]? || "").gsub(/\D/, "")
      return resolve(digits) if digits.size >= 8
      @msg.sender
    end

    def owner? : Bool
      known = @owner
      return known unless known.nil?
      @owner = check_owner
    end

    def allowed? : Bool
      info = Commands::REGISTRY[@name]?
      return owner? if info && info.owner_only
      case mode
      when "owner" then owner?
      when "group" then owner? || @msg.group?
      else              true
      end
    end

    private def resolve(digits : String) : String
      lid = "#{digits}@lid"
      @client.phone_for(lid) ? lid : Crwa::CR.jid(digits)
    end

    private def check_owner : Bool
      return true if @msg.from_me?
      mine = identities(@client.me)
      identities(@msg.sender).any? { |id| mine.includes?(id) || @store.owner?(id) }
    end
  end
end
