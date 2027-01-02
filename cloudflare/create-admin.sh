#!/usr/bin/env bash
# Run interactively from the repo root. Only the bcrypt digest goes to D1.
set -euo pipefail
case "${1:-}" in
  --local|--remote) target=$1 ;;
  *) echo "Usage: bash cloudflare/create-admin.sh --local|--remote" >&2; exit 2 ;;
esac

read -r -p "New CMS email ($target): " email
read -r -s -p "New password (16 to 72 bytes): " password
printf '\n'
read -r -s -p "Repeat password: " confirmation
printf '\n'
[[ $confirmation == "$password" ]] || { echo "Passwords differ" >&2; exit 1; }
umask 077
statement=$(mktemp)
trap 'rm -f "$statement"' EXIT
printf '%s\n%s\n' "$email" "$password" | docker compose exec -T web bundle exec ruby -rbcrypt -e '
  email = STDIN.gets.chomp.strip.downcase
  password = STDIN.gets.chomp
  abort("Invalid email") unless email.match?(/\A[a-z0-9._+%-]+@[a-z0-9.-]+\.[a-z]+\z/)
  abort("Use 16 to 72 bytes") unless password.bytesize.between?(16, 72)
  digest = BCrypt::Password.create(password)
  puts "INSERT INTO users(email, password_digest, created_at, updated_at)"
  puts "VALUES (\x27#{email}\x27, \x27#{digest}\x27, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);"
  puts "UPDATE cms_state SET revision=hex(randomblob(16)) WHERE id=1;"
' > "$statement"
unset email password confirmation
./node_modules/.bin/wrangler d1 execute DB "$target" --file "$statement"
