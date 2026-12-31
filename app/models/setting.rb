# Site-wide settings. There is one row, or none until the settings are first saved.
class Setting < ApplicationRecord
  validates :site_name, presence: true
  validates :github_url, format: { with: %r{\Ahttps://\S+\z}, message: "must start with https://" }, allow_blank: true

  def self.current = first || new
end
