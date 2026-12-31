# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers", preload: false

# The text editor in the CMS. The post editor loads it, so visitors never download it.
pin "codemirror", preload: false
pin_all_from "app/javascript/editor", under: "editor", preload: false
