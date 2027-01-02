class Post < ApplicationRecord
  scope :published, -> { where(published: true, published_at: ..Time.current) }
  scope :newest_first, -> { order(published_at: :desc, id: :desc) }
  scope :tagged, ->(tag) {
    if connection_pool.db_config.adapter == "sqlite3"
      where("EXISTS (SELECT 1 FROM json_each(posts.tags) WHERE value = ?)", tag)
    else
      where("? = ANY (tags)", tag)
    end
  }

  normalizes :tags, with: ->(tags) { tags.map(&:strip).compact_blank.uniq }

  before_validation :build_slug, if: -> { slug.blank? }
  before_validation -> { self.published_at ||= Time.current }, if: :published?

  validates :title, presence: true
  validates :slug, uniqueness: true, format: {
    with: /\A[a-z0-9]+(-[a-z0-9]+)*\z/, message: "can only have small letters, numbers and dashes"
  }

  def self.topics
    published.pluck(:tags).flatten.tally.sort_by { |tag, count| [ -count, tag ] }.map(&:first)
  end

  def to_param = slug_in_database

  def summary_or_excerpt
    summary.presence || Markdown.new(body).excerpt
  end

  def previous
    self.class.published.newest_first.where("(published_at, id) < (?, ?)", published_at, id).first
  end

  def status
    return :draft unless published?
    published_at.future? ? :scheduled : :published
  end

  # The CMS edits tags as one line: "Rails, CMS".
  def tag_list = tags.join(", ")

  def tag_list=(list)
    self.tags = list.split(",")
  end

  private

  def build_slug
    self.slug = title.to_s.delete("'’").parameterize
  end
end
