require "vips"

# The 1200 by 630 picture that Facebook, X and others show with a shared link:
# a drawn frame from lib/share_image, with a title written on it.
class ShareImage
  FOLDER = Rails.root.join("lib/share_image")
  FONT = FOLDER.join("Tinos-Bold.ttf").to_s
  WHITE = [ 255, 255, 255 ].freeze

  # Where the words go in each frame, and the font sizes to try, largest first.
  LAYOUTS = {
    title: { left: 96, top: 88, width: 1008, height: 350, sizes: [ 84, 72, 60, 50, 42 ] },
    site: { left: 96, top: 350, width: 1008, height: 180, sizes: [ 56, 46, 38 ] }
  }.freeze

  def self.for_title(title) = new(:title, title)
  def self.for_site(summary) = new(:site, summary)

  def initialize(layout, words)
    @layout = layout
    @words = words.to_s.squish.truncate(180, separator: " ", omission: "…")
  end

  def to_png
    frame = Vips::Image.new_from_file(FOLDER.join("#{@layout}.png").to_s)
    frame = write_words_on(frame) if @words.present?
    frame.pngsave_buffer
  end

  private

  def write_words_on(frame)
    area = LAYOUTS.fetch(@layout)
    letters = fit_letters(area)
    ink = letters.new_from_image(WHITE).copy(interpretation: :srgb).bandjoin(letters)

    frame.composite(ink, :over, x: area[:left], y: area[:top]).flatten
  end

  def fit_letters(area)
    size = area[:sizes].find { |size| draw(size, area[:width]).height <= area[:height] }
    return balance(size, area[:width]) if size

    letters = draw(area[:sizes].last, area[:width])
    letters.crop(0, 0, letters.width, area[:height])
  end

  # Narrows the lines while their number stays the same, so the last one isn't a single word.
  def balance(size, width)
    widest = draw(size, width)
    narrower = (width - 60).step(width / 2, -60).lazy.map { |narrow| draw(size, narrow) }
    narrower.take_while { |letters| letters.height <= widest.height }.to_a.last || widest
  end

  def draw(size, width)
    Vips::Image.text(CGI.escapeHTML(@words), font: "Tinos Bold #{size}", fontfile: FONT, width: width, dpi: 72, wrap: :word_char)
  end
end
