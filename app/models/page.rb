# The four fixed pages. Each works before anyone has edited it, using the text below.
class Page < ApplicationRecord
  DEFAULTS = {
    "home" => {
      heading: "Hi, I’m JC. I build software and write down how it went.",
      introduction: "This is my home page. You’ll find my [blog](/blog), the [projects](/projects) I’ve made, " \
        "including the open source ones, and a page [about me](/about)."
    },
    "blog" => { heading: "Blog" },
    "projects" => { heading: "Projects" },
    "about" => {
      heading: "About me",
      introduction: "I’m JC Frane, a software developer. This site is where I keep the things I make " \
        "and what I learned making them."
    }
  }.freeze

  include HasPicture

  has_picture :photo

  validates :key, inclusion: { in: DEFAULTS.keys }, uniqueness: true
  validates :heading, presence: true

  def self.at(key)
    find_by(key: key) || new(key: key, **DEFAULTS.fetch(key))
  end

  def to_param = key

  def tools
    { "On the server" => server_tools, "In the browser" => browser_tools, "On the phone" => phone_tools }.compact_blank
  end
end
