import { Controller } from "@hotwired/stimulus"

// Asks before you leave a form with changes you haven't saved.
export default class extends Controller {
  connect() {
    // A form that failed to save comes back with its changes, and still needs saving.
    this.changed = this.element.querySelector("[aria-invalid=true]") !== null
    window.addEventListener("beforeunload", this.warn)
    document.addEventListener("turbo:before-visit", this.warn)
  }

  disconnect() {
    window.removeEventListener("beforeunload", this.warn)
    document.removeEventListener("turbo:before-visit", this.warn)
  }

  change() {
    this.changed = true
  }

  save() {
    this.changed = false
  }

  warn = (event) => {
    if (!this.changed) return
    if (event.type === "beforeunload" || !confirm("Leave without saving your changes?")) event.preventDefault()
  }
}
