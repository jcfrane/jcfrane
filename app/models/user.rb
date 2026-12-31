# The person who can sign in to the CMS. Created with `bin/rails cms:user`.
class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :delete_all

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true
end
