class Project < ApplicationRecord
  SECTIONS = %w[ featured open_source other ].freeze

  include HasPicture

  has_picture :picture

  enum :section, SECTIONS.index_by(&:itself), validate: true

  scope :in_order, -> { order(:position, :id) }
  scope :on_home_page, -> { where(on_home_page: true) }

  before_create -> { self.position = Project.maximum(:position).to_i + 1 if position.zero? }

  validates :name, presence: true
  validates :url, format: { with: %r{\Ahttps?://\S+\z}, message: "must start with https://" }, allow_blank: true

  # Swaps places with the project above (-1) or below (1) it in the same section.
  def move(step)
    neighbours = self.class.where(section: section).in_order.to_a
    index = neighbours.index(self)
    target = index + step
    return unless target.between?(0, neighbours.size - 1)

    positions = neighbours.map(&:position)
    neighbours[index], neighbours[target] = neighbours[target], neighbours[index]
    transaction do
      neighbours.zip(positions) { |project, position| project.update_columns(position: position) }
    end
  end
end
