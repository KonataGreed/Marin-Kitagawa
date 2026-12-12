module Crwa
  class Client
    private def send_retry(node : WANode)
      return previous_def if @retries[node.attrs["id"]] < MAX_RETRIES
      Trace.warn "giving up on message #{node.attrs["id"]}"
      send_ack(node)
    end
  end
end
