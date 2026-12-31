import { Controller } from "@hotwired/stimulus"

// Light, dark, or the same as the computer. The choice is kept in this browser.
export default class extends Controller {
  static targets = ["button"]

  connect() {
    this.show(document.documentElement.dataset.theme)
  }

  choose({ params }) {
    localStorage.setItem("cms-theme", params.name)
    document.documentElement.dataset.theme = params.name
    this.show(params.name)
  }

  show(theme) {
    this.buttonTargets.forEach((button) => button.setAttribute("aria-pressed", button.dataset.themeNameParam === theme))
  }
}
