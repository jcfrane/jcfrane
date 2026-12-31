import {
  EditorState, EditorView, HighlightStyle, defaultKeymap, drawSelection, history, historyKeymap, indentLess, indentMore,
  keymap, markdown, markdownLanguage, placeholder, search, searchKeymap, syntaxHighlighting, tags
} from "codemirror"
import { formats, link } from "editor/formatting"

const colors = HighlightStyle.define([
  { tag: tags.heading1, fontSize: "1.4em", fontWeight: "700" },
  { tag: tags.heading2, fontSize: "1.25em", fontWeight: "700" },
  { tag: tags.heading, fontSize: "1.1em", fontWeight: "700" },
  { tag: tags.strong, fontWeight: "700" },
  { tag: tags.emphasis, fontStyle: "italic" },
  { tag: tags.strikethrough, textDecoration: "line-through" },
  { tag: tags.link, color: "var(--accent)" },
  { tag: tags.url, color: "var(--muted)" },
  { tag: tags.monospace, fontFamily: "var(--mono)", fontSize: ".92em", color: "var(--code)" },
  { tag: tags.quote, color: "var(--muted)", fontStyle: "italic" },
  { tag: [tags.processingInstruction, tags.contentSeparator, tags.labelName], color: "var(--faint)" }
])

const inList = ({ state }) => /^\s*([-*+]|\d+[.)]) /.test(state.doc.lineAt(state.selection.main.head).text)

// Puts the editor in `parent`. `onFiles` gets pictures that are pasted or dropped.
export function createEditor({ parent, text, label, onChange, onFiles, onScroll }) {
  const format = (name) => (view) => { formats[name](view); return true }

  return new EditorView({
    parent,
    state: EditorState.create({
      doc: text,
      extensions: [
        history(),
        drawSelection(),
        search({ top: true }),
        markdown({ base: markdownLanguage }),
        syntaxHighlighting(colors),
        EditorView.lineWrapping,
        EditorView.contentAttributes.of({ "aria-label": label, spellcheck: "true", autocorrect: "on", autocapitalize: "sentences" }),
        placeholder("Write your post. You can paste or drop pictures here."),
        keymap.of([
          { key: "Mod-b", run: format("bold") },
          { key: "Mod-i", run: format("italic") },
          { key: "Mod-k", run: format("link") },
          { key: "Mod-e", run: format("code") },
          // Elsewhere Tab leaves the editor, so the keyboard never gets stuck in it.
          { key: "Tab", run: (view) => inList(view) && indentMore(view), shift: (view) => inList(view) && indentLess(view) },
          ...searchKeymap, ...historyKeymap, ...defaultKeymap
        ]),
        EditorView.updateListener.of((update) => { if (update.docChanged) onChange() }),
        EditorView.domEventHandlers({
          scroll: () => { onScroll() },
          paste: (event, view) => {
            if (takeFiles(event, event.clipboardData, onFiles)) return true

            const address = event.clipboardData.getData("text/plain").trim()
            if (view.state.selection.main.empty || !/^https?:\/\/\S+$/.test(address)) return false
            event.preventDefault()
            link(view, address)
            return true
          },
          drop: (event, view) => {
            const position = view.posAtCoords({ x: event.clientX, y: event.clientY })
            if (!takeFiles(event, event.dataTransfer, onFiles, position)) return false
            return true
          }
        })
      ]
    })
  })
}

function takeFiles(event, data, onFiles, position) {
  // Text copied from Word and others comes with a picture of itself, so text wins.
  const files = data.types.includes("text/plain") ? [] : [...data.files].filter((file) => file.type.startsWith("image/"))
  if (files.length === 0) return false

  event.preventDefault()
  onFiles(files, position)
  return true
}
