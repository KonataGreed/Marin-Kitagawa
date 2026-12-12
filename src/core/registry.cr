module Bot
  record CommandInfo, name : String, category : String, description : String, usage : String,
    owner_only : Bool, group_only : Bool, admin_only : Bool, handler : Proc(Context, Nil)

  module Commands
    REGISTRY = {} of String => CommandInfo
    ORDER    = ["General", "Group", "Admin", "Tools", "Stickers", "Owner"]

    @@category = "General"

    def self.group(name : String)
      @@category = name
      yield
    end

    def self.register(name : String, description : String, usage : String = "",
                      owner_only : Bool = false, group_only : Bool = false,
                      admin_only : Bool = false, &handler : Context ->)
      REGISTRY[name] = CommandInfo.new(name, @@category, description, usage, owner_only,
        group_only || admin_only, admin_only, handler)
    end

    def self.grouped : Array({String, Array(CommandInfo)})
      REGISTRY.values.group_by(&.category).to_a.sort_by do |category, _|
        ORDER.index(category) || ORDER.size
      end
    end
  end
end
