FROM ruby:4.0-slim-trixie AS base
WORKDIR /app
ENV RAILS_ENV=production \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_PATH=/usr/local/bundle \
    BUNDLE_WITHOUT=development:test \
    MALLOC_ARENA_MAX=2 \
    VIPS_CONCURRENCY=1

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y ca-certificates libpq5 libvips42t64 && \
    rm -rf /var/lib/apt/lists/*

FROM base AS build
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential libpq-dev libyaml-dev pkg-config
COPY Gemfile Gemfile.lock .ruby-version ./
RUN bundle install && \
    rm -rf /usr/local/bundle/ruby/*/cache && \
    bundle exec bootsnap precompile -j 1 --gemfile

COPY Rakefile config.ru ./
COPY app app/
COPY bin bin/
COPY config config/
COPY db db/
COPY lib lib/
COPY public public/
COPY vendor vendor/
RUN bundle exec bootsnap precompile -j 1 app/ lib/ && \
    SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile && \
    rm -f tmp/local_secret.txt

FROM base
COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --from=build /app /app
RUN groupadd --gid 1000 rails && useradd --uid 1000 --gid rails --create-home rails && \
    mkdir -p tmp/pids log storage && chown -R rails:rails tmp log storage
USER rails
EXPOSE 3000
CMD ["bin/rails", "server", "-b", "0.0.0.0", "-p", "3000"]
