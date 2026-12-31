class Project < ApplicationRecord
  SECTIONS = %w[ featured open_source other ].freeze

  has_one_attached :picture

  enum :section, SECTIONS.index_by(&:itself), validate: true

  scope :in_order, -> { order(:position, :id) }
  scope :on_home_page, -> { where(on_home_page: true) }

  validates :name, presence: true
  validates :url, format: { with: %r{\Ahttps?://\S+\z}, message: "must start with https://" }, allow_blank: true
end
