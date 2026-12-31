# An uploaded picture that browsers can show and libvips can resize.
module HasPicture
  extend ActiveSupport::Concern

  TYPES = %w[ image/png image/jpeg image/webp image/gif ].freeze
  MAX_SIZE = 10.megabytes

  class_methods do
    def has_picture(name)
      has_one_attached name
      validate { check_picture(name) if public_send(name).attached? }
    end
  end

  private

  def check_picture(name)
    picture = public_send(name)

    if !picture.content_type.in?(TYPES)
      errors.add(name, "must be a PNG, JPEG, WebP or GIF picture")
    elsif picture.byte_size > MAX_SIZE
      errors.add(name, "must be smaller than 10 MB")
    end
  end
end
