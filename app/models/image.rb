# A picture placed inside a post or page. Its address, /images/1, never changes.
class Image < ApplicationRecord
  include HasPicture

  has_picture :file
  validates :file, presence: { message: "is missing" }

  # GIFs stay as they are, because resizing would stop the animation.
  def display_file
    file.content_type == "image/gif" ? file : file.variant(resize_to_limit: [ 1360, 1360 ])
  end
end
