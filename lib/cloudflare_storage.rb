require "net/http"

# Only the container can reach this Worker entrypoint. No Cloudflare API key
# or public HTTP endpoint is needed for Rails to read D1 and R2.
module CloudflareStorage
  class Conflict < StandardError; end

  def self.call(request)
    endpoint = URI(ENV.fetch("CLOUDFLARE_STORAGE"))
    http = Net::HTTP.new(endpoint.host, endpoint.port, nil)
    http.open_timeout = 5
    http.read_timeout = 30
    response = http.request(request)
    raise Conflict if response.code == "409"
    raise ActiveStorage::FileNotFoundError if response.code == "404"
    raise IOError, "Storage returned HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    response.body
  end

  def self.read(path)
    JSON.parse(call(Net::HTTP::Get.new(path)))
  end

  def self.commit(data)
    request = Net::HTTP::Post.new("/commit", "Content-Type" => "application/json")
    request.body = JSON.generate(data)
    JSON.parse(call(request)).fetch("revision")
  end
end
