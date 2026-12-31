import { Controller } from "@hotwired/stimulus"

// The post editor: switches between writing and preview, and uploads pictures.
// The Preview button submits the form into the frame, so it needs no code of its own.
export default class extends Controller {
  static targets = ["body", "frame", "tools", "message", "writeButton", "previewButton"]

  write() {
    this.show(false)
  }

  preview() {
    this.show(true)
  }

  show(preview) {
    this.frameTarget.hidden = !preview
    this.bodyTarget.hidden = preview
    this.toolsTarget.hidden = preview
    this.writeButtonTarget.setAttribute("aria-pressed", !preview)
    this.previewButtonTarget.setAttribute("aria-pressed", preview)
  }

  async upload({ target }) {
    const file = target.files[0]
    if (!file) return

    const data = new FormData()
    data.append("file", file)
    target.value = ""
    this.messageTarget.textContent = "Uploading…"

    try {
      const token = document.querySelector("meta[name=csrf-token]")?.content
      const response = await fetch("/admin/images", { method: "POST", body: data, headers: { "X-CSRF-Token": token, Accept: "application/json" } })
      const result = await response.json()
      if (!response.ok) throw new Error(result.error)

      this.insert(result.url)
      this.messageTarget.textContent = "Added. Describe the picture between the square brackets."
    } catch (error) {
      this.messageTarget.textContent = error.message?.startsWith("The picture") ? error.message : "The upload failed. Check your connection and try again."
    }
  }

  insert(url) {
    const body = this.bodyTarget
    const start = body.selectionStart
    const description = "Describe the picture"
    body.setRangeText(`\n\n![${description}](${url})\n\n`, start, body.selectionEnd, "end")
    body.focus()
    body.setSelectionRange(start + 4, start + 4 + description.length)
    body.dispatchEvent(new Event("input", { bubbles: true }))
  }
}
