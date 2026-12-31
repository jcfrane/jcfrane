# Site-wide settings. There is one row, or none until the settings are first saved.
class Setting < ApplicationRecord
  include HasPicture

  has_picture :share_image

  normalizes :x_username, with: ->(name) { name.strip.delete_prefix("@") }
  # Google shows the code inside a whole tag, so accept that too.
  normalizes :google_verification, with: ->(code) { code[/content="([^"]+)"/, 1] || code.strip }

  validates :site_name, presence: true
  validates :github_url, format: { with: %r{\Ahttps://\S+\z}, message: "must start with https://" }, allow_blank: true

  def self.current = first || new
end
