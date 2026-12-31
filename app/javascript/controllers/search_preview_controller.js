import { Controller } from "@hotwired/stimulus"

const TITLE_LENGTH = 60
const SUMMARY_LENGTH = 155
const FACEBOOK_SUMMARY_LENGTH = 90

// Shows how the page being edited will look on Google, Facebook and X, and warns when it won't fit.
export default class extends Controller {
  static targets = [
    "title", "heading", "summary", "slugField", "slug", "tab", "panel", "image",
    "googleTitle", "googleSummary", "facebookTitle", "facebookSummary", "titleCheck", "summaryCheck"
  ]
  // image: the address of a fixed picture, or of one that is drawn when a title is added to it
  static values = { site: String, fallback: String, home: Boolean, image: String }

  connect() {
    this.update()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  show({ currentTarget }) {
    const { name } = currentTarget.dataset
    this.tabTargets.forEach((tab) => tab.setAttribute("aria-pressed", tab.dataset.name === name))
    this.panelTargets.forEach((panel) => { panel.hidden = panel.dataset.name !== name })
  }

  update() {
    const heading = this.hasHeadingTarget ? this.headingTarget.value.trim() : ""
    const own = this.titleTarget.value.trim() || (this.homeValue ? "" : heading)
    const title = own ? `${own}: ${this.siteValue}` : this.siteValue
    const summary = this.summaryTarget.value.trim()
    const shownSummary = summary || this.fallbackValue || "The first lines of the post."

    this.googleTitleTarget.textContent = cut(title, TITLE_LENGTH)
    this.googleSummaryTarget.textContent = cut(shownSummary, SUMMARY_LENGTH)
    this.facebookTitleTarget.textContent = own || this.siteValue
    this.facebookSummaryTarget.textContent = cut(shownSummary, FACEBOOK_SUMMARY_LENGTH)
    if (this.hasSlugFieldTarget) this.slugTarget.textContent = this.slugFieldTarget.value || "made-from-the-title"

    this.check(this.titleCheckTarget, title.length, TITLE_LENGTH, "Title")
    this.check(this.summaryCheckTarget, summary.length, SUMMARY_LENGTH, "Summary")

    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.drawImage(heading || own), this.drawn ? 500 : 0)
  }

  drawImage(title) {
    this.drawn = true
    const address = this.homeValue ? this.imageValue : `${this.imageValue}?${new URLSearchParams({ title })}`
    this.imageTargets.forEach((image) => { if (image.getAttribute("src") !== address) image.src = address })
  }

  check(target, length, limit, name) {
    target.className = length > limit ? "check-warning" : "check-ok"
    if (length === 0) target.textContent = `${name} is filled in for you`
    else if (length > limit) target.textContent = `${name} will be cut off on Google (${length} of ${limit} characters)`
    else target.textContent = `${name} fits (${length} of ${limit} characters)`
  }
}

function cut(text, length) {
  return text.length > length ? `${text.slice(0, length).replace(/\s+\S*$/, "")} ...` : text
}
