import { Controller } from "@hotwired/stimulus"
import { undo, redo } from "codemirror"
import { createEditor } from "editor/setup"
import { formats } from "editor/formatting"

const RETURN_KEY = "editor-return"
const token = () => document.querySelector("meta[name=csrf-token]")?.content

// The Markdown editor for posts. It takes the place of a text area, which still sends the text with the form.
export default class extends Controller {
  static targets = ["shell", "mount", "body", "frame", "modeButton", "fullButton", "count", "message", "restore", "restoreTime", "save"]
  static values = { previewUrl: String, uploadUrl: String }

  connect() {
    this.full = false
    this.preview = false
    this.form = this.bodyTarget.form
    this.wide = window.matchMedia("(min-width: 900px)")
    this.view = createEditor({
      parent: this.mountTarget,
      text: this.bodyTarget.value,
      label: "Post, in Markdown",
      onChange: () => this.changed(),
      onFiles: (files, position) => this.uploadAll(files, position),
      onScroll: () => this.followScroll()
    })
    this.bodyTarget.hidden = true
    this.wide.addEventListener("change", this.layout)

    this.count()
    this.returnToPlace()
    this.offerBackup()
  }

  disconnect() {
    clearTimeout(this.timer)
    this.wide.removeEventListener("change", this.layout)
    this.setFull(false)
    this.view.destroy()
    this.bodyTarget.hidden = false
  }

  // Text

  changed() {
    this.bodyTarget.value = this.text
    this.bodyTarget.dispatchEvent(new Event("input", { bubbles: true }))
    clearTimeout(this.timer)
    this.timer = setTimeout(() => {
      this.count()
      this.backUp()
      this.refreshPreview()
    }, 400)
  }

  get text() {
    return this.view.state.doc.toString()
  }

  count() {
    const words = this.text.match(/[\p{L}\p{N}][\p{L}\p{N}'’-]*/gu)?.length ?? 0
    this.countTarget.textContent = `${words} ${words === 1 ? "word" : "words"}, ${Math.max(1, Math.round(words / 220))} min read`
  }

  format({ params }) {
    formats[params.format](this.view)
    this.view.focus()
  }

  undo() {
    undo(this.view)
    this.view.focus()
  }

  redo() {
    redo(this.view)
    this.view.focus()
  }

  focus() {
    this.view.focus()
  }

  keydown(event) {
    if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "s") {
      event.preventDefault()
      this.form.requestSubmit(this.saveTarget)
    } else if (event.key === "Escape" && this.full && !event.defaultPrevented) {
      this.setFull(false)
    }
  }

  // Writing, preview and full screen

  mode({ params }) {
    this.preview = params.mode === "preview"
    this.layout()
    if (!this.preview) this.view.focus()
  }

  toggleFull() {
    this.setFull(!this.full)
    this.view.focus()
  }

  setFull(full) {
    this.full = full
    this.shellTarget.classList.toggle("editor-full", full)
    this.fullButtonTarget.setAttribute("aria-pressed", full)
    document.documentElement.classList.toggle("no-scroll", full)
    // Keep the keyboard out of the page behind the full-screen editor.
    for (let node = this.shellTarget; node && node !== document.body; node = node.parentElement) {
      for (const sibling of node.parentElement?.children ?? []) if (sibling !== node) sibling.inert = full
    }
    this.layout()
  }

  layout = () => {
    const both = this.full && this.wide.matches
    this.mountTarget.hidden = this.preview && !both
    this.frameTarget.hidden = !this.preview && !both
    this.modeButtonTargets.forEach((button) => {
      button.setAttribute("aria-pressed", (button.dataset.editorModeParam === "preview") === this.preview)
    })
    this.shellTarget.classList.toggle("editor-both", both)
    this.refreshPreview()
  }

  async refreshPreview() {
    if (this.frameTarget.hidden) return

    const title = this.form.elements["post[title]"].value
    const text = this.text
    if (this.previewed === title + text) return
    this.previewed = title + text

    const data = new FormData()
    data.append("post[title]", title)
    data.append("post[body]", text)
    try {
      const response = await fetch(this.previewUrlValue, { method: "POST", body: data, headers: { "X-CSRF-Token": token() } })
      if (!response.ok || response.redirected) throw new Error()
      const html = await response.text()
      if (this.previewed === title + text) this.showPreview(html)
    } catch {
      this.previewed = null
      this.messageTarget.textContent = "The preview couldn’t load. Check your connection, and that you’re still signed in."
    }
  }

  // Swaps only the article once the frame has loaded, so the preview doesn't flicker or lose its place.
  showPreview(html) {
    const article = this.frameTarget.contentDocument?.querySelector("article")
    if (article) article.replaceWith(new DOMParser().parseFromString(html, "text/html").querySelector("article"))
    else this.frameTarget.srcdoc = html
  }

  followScroll() {
    if (this.frameTarget.hidden || !this.view) return
    const { scrollTop, scrollHeight, clientHeight } = this.view.scrollDOM
    const page = this.frameTarget.contentDocument?.documentElement
    if (page && scrollHeight > clientHeight) {
      page.scrollTop = (scrollTop / (scrollHeight - clientHeight)) * (page.scrollHeight - page.clientHeight)
    }
  }

  // Pictures

  choose({ target }) {
    this.uploadAll([...target.files])
    target.value = ""
  }

  async uploadAll(files, position = this.view.state.selection.main.head) {
    const uploads = files.map((file) => ({ file, marker: `![Uploading ${file.name.replace(/[[\]]/g, "")} ${crypto.randomUUID().slice(0, 4)}…]()` }))
    const insert = `\n\n${uploads.map(({ marker }) => marker).join("\n\n")}\n\n`
    this.view.dispatch({ changes: { from: position, insert }, selection: { anchor: position + insert.length }, userEvent: "input" })
    this.messageTarget.textContent = "Uploading…"

    const problems = (await Promise.all(uploads.map((upload) => this.upload(upload)))).filter(Boolean)
    this.messageTarget.textContent = problems[0] ?? "Added. Describe the picture between the square brackets."
  }

  // Returns what went wrong, or nothing.
  async upload({ file, marker }) {
    const data = new FormData()
    data.append("file", file)
    try {
      const response = await fetch(this.uploadUrlValue, { method: "POST", body: data, headers: { "X-CSRF-Token": token(), Accept: "application/json" } })
      const result = await response.json()
      this.replace(marker, response.ok ? `![Describe the picture](${result.url})` : "")
      return response.ok ? null : result.error
    } catch {
      this.replace(marker, "")
      return "The upload failed. Check your connection and try again."
    }
  }

  replace(marker, insert) {
    const from = this.text.indexOf(marker)
    if (from < 0) return
    const selection = insert ? { anchor: from + 2, head: from + 2 + "Describe the picture".length } : undefined
    this.view.dispatch({ changes: { from, to: from + marker.length, insert }, selection, userEvent: "input" })
    if (insert) this.view.focus()
  }

  // Safety net: unsaved text is kept in this browser, in case the tab closes or the connection drops.

  get backupKey() {
    return `editor-backup:${new URL(this.form.action).pathname}`
  }

  backUp() {
    localStorage.setItem(this.backupKey, JSON.stringify({ text: this.text, at: Date.now() }))
  }

  offerBackup() {
    const backup = JSON.parse(localStorage.getItem(this.backupKey))
    if (!backup) return
    // After a failed save the form shows the new text again, but it's still only here.
    if (backup.text === this.text) return this.saveFailed || this.discard()

    this.restoreTimeTarget.textContent = new Date(backup.at).toLocaleString([], { dateStyle: "medium", timeStyle: "short" })
    this.restoreTarget.hidden = false
  }

  restore() {
    const { text } = JSON.parse(localStorage.getItem(this.backupKey))
    this.view.dispatch({ changes: { from: 0, to: this.view.state.doc.length, insert: text }, userEvent: "input" })
    this.restoreTarget.hidden = true
    this.view.focus()
  }

  discard() {
    localStorage.removeItem(this.backupKey)
    this.restoreTarget.hidden = true
  }

  // Saving loads the page again, so remember the place in the text.

  submit() {
    this.backUp()
    const place = { key: this.backupKey, text: this.text, full: this.full, head: this.view.state.selection.main.head, top: this.view.scrollDOM.scrollTop, focused: this.view.hasFocus }
    sessionStorage.setItem(RETURN_KEY, JSON.stringify(place))
  }

  returnToPlace() {
    const place = JSON.parse(sessionStorage.getItem(RETURN_KEY))
    sessionStorage.removeItem(RETURN_KEY)
    if (place?.text !== this.text) return this.layout()

    const saved = document.querySelector(".notice")?.textContent
    if (saved) localStorage.removeItem(place.key)
    this.saveFailed = !saved
    this.messageTarget.textContent = saved ?? "Not saved. Something in the form needs fixing."
    this.setFull(place.full)
    this.view.dispatch({ selection: { anchor: place.head } })
    if (place.focused || place.full) this.view.focus()
    requestAnimationFrame(() => { this.view.scrollDOM.scrollTop = place.top })
  }
}
