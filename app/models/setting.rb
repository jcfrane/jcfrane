# Site-wide settings. There is one row, or none until the settings are first saved.
class Setting < ApplicationRecord
  validates :site_name, presence: true

  def self.current = first || new
end
