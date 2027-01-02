require_relative "../../cloudflare_storage"

# All URLs use the Rails proxy. The bucket has no public URL or S3 credentials.
class ActiveStorage::Service::WorkerService < ActiveStorage::Service
  def initialize(**)
    @public = false
  end

  def upload(key, io, checksum: nil, **)
    request = Net::HTTP::Put.new("/files/#{key}")
    request.body = io.read
    request["Content-MD5"] = checksum || OpenSSL::Digest::MD5.base64digest(request.body)
    CloudflareStorage.call(request)
  end

  def download(key)
    data = CloudflareStorage.call(Net::HTTP::Get.new("/files/#{key}")).b
    block_given? ? yield(data) : data
  end

  def download_chunk(key, range)
    request = Net::HTTP::Get.new("/files/#{key}")
    request.range = range
    CloudflareStorage.call(request).b
  end

  def exist?(key)
    CloudflareStorage.call(Net::HTTP::Head.new("/files/#{key}"))
    true
  rescue ActiveStorage::FileNotFoundError
    false
  end

  def delete(key)
    # Delete replaced files only after D1 accepts the replacement.
    Thread.current.fetch(:r2_deletes) << key
  end

  def delete_prefixed(prefix)
    # Tracked variants are separate blobs with individual delete callbacks.
    raise ArgumentError unless prefix.start_with?("variants/") && ActiveStorage.track_variants
  end
end
