import { Controller } from "@hotwired/stimulus"

// The "Copy link" button. It stays hidden where copying can't work.
export default class extends Controller {
  static targets = ["label"]
  static values = { text: String }

  connect() {
    this.element.hidden = !navigator.clipboard
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.textValue)
      this.labelTarget.textContent = "Link copied"
    } catch {
      this.labelTarget.textContent = "Couldn’t copy the link"
    }
  }
}
