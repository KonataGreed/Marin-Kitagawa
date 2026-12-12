module Bot
  class App
    private def link_owner_lids(client : Crwa::Client)
      @store.owners.each do |number|
        begin
          lid = client.lid_for(number)
          @store.add_owner(Crwa::CR.user(lid)) if lid
        rescue
        end
      end
    end
  end
end
