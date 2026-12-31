import { Controller } from "@hotwired/stimulus"

const TITLE_LENGTH = 60
const SUMMARY_LENGTH = 155

// Shows how the page being edited will look on Google, and warns when it won't fit.
export default class extends Controller {
  static targets = ["title", "heading", "summary", "slugField", "slug", "previewTitle", "previewSummary", "titleCheck", "summaryCheck"]
  static values = { site: String, fallback: String, home: Boolean }

  connect() {
    this.update()
  }

  update() {
    const own = this.titleTarget.value.trim() || (this.hasHeadingTarget && !this.homeValue ? this.headingTarget.value.trim() : "")
    const title = own ? `${own}: ${this.siteValue}` : this.siteValue
    const summary = this.summaryTarget.value.trim()

    this.previewTitleTarget.textContent = cut(title, TITLE_LENGTH)
    this.previewSummaryTarget.textContent = cut(summary || this.fallbackValue || "The first lines of the post.", SUMMARY_LENGTH)
    if (this.hasSlugFieldTarget) this.slugTarget.textContent = this.slugFieldTarget.value || "made-from-the-title"

    this.check(this.titleCheckTarget, title.length, TITLE_LENGTH, "Title")
    this.check(this.summaryCheckTarget, summary.length, SUMMARY_LENGTH, "Summary")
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
