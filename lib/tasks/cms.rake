namespace :cms do
  desc "Create the CMS user, or give them a new password: bin/rails cms:user EMAIL=me@example.com"
  task user: :environment do
    email = ENV["EMAIL"].presence || abort("Add your email: bin/rails cms:user EMAIL=me@example.com")
    password = SecureRandom.base58(24)

    user = User.find_or_initialize_by(email: email)
    user.update!(password: password)
    user.sessions.delete_all

    puts "Sign in at /admin with #{user.email} and this password: #{password}"
    puts "Save it in your password manager. Run this again for a new one."
  end
end
