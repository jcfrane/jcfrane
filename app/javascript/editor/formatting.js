import { EditorSelection } from "codemirror"

// What the toolbar buttons and shortcuts do. Each one can be undone, and pressing it again takes it off.
export const formats = {
  bold: (view) => wrap(view, "**"),
  italic: (view) => wrap(view, "_"),
  code: (view) => wrap(view, "`"),
  heading,
  quote: (view) => prefix(view, /^> ?/, () => "> "),
  list: (view) => prefix(view, /^\s*[-*+] /, () => "- "),
  numbers: (view) => prefix(view, /^\s*\d+[.)] /, (index) => `${index + 1}. `),
  link: (view) => link(view, "https://"),
  codeblock
}

function wrap(view, mark) {
  const { state } = view
  const size = mark.length

  view.dispatch(state.changeByRange(({ from, to }) => {
    const text = state.sliceDoc(from, to)
    const around = state.sliceDoc(from - size, from) === mark && state.sliceDoc(to, to + size) === mark
    const inside = text.length >= size * 2 && text.startsWith(mark) && text.endsWith(mark)

    if (around) {
      return {
        changes: [{ from: from - size, to: from }, { from: to, to: to + size }],
        range: EditorSelection.range(from - size, to - size)
      }
    }
    if (inside) {
      const bare = text.slice(size, -size)
      return { changes: { from, to, insert: bare }, range: EditorSelection.range(from, from + bare.length) }
    }
    return {
      changes: [{ from, insert: mark }, { from: to, insert: mark }],
      range: EditorSelection.range(from + size, to + size)
    }
  }), { userEvent: "input", scrollIntoView: true })
}

// Goes from plain text to a heading, to a smaller heading, and back.
function heading(view) {
  const line = view.state.doc.lineAt(view.state.selection.main.head)
  const current = line.text.match(/^#+ /)?.[0] ?? ""
  const next = { "": "## ", "## ": "### " }[current] ?? ""

  view.dispatch({ changes: { from: line.from, to: line.from + current.length, insert: next }, userEvent: "input" })
}

function prefix(view, pattern, make) {
  const { doc, selection } = view.state
  const lines = []
  for (let number = doc.lineAt(selection.main.from).number; number <= doc.lineAt(selection.main.to).number; number++) {
    lines.push(doc.line(number))
  }
  const filled = lines.length > 1 ? lines.filter((line) => line.text.trim()) : lines
  const remove = filled.every((line) => pattern.test(line.text))

  view.dispatch({
    changes: filled.map((line, index) => {
      const length = line.text.match(pattern)?.[0].length ?? 0
      return { from: line.from, to: line.from + length, insert: remove ? "" : make(index) }
    }),
    userEvent: "input"
  })
}

export function link(view, address) {
  const { from, to } = view.state.selection.main
  const text = view.state.sliceDoc(from, to) || "link text"
  const typed = address === "https://"
  const start = from + 1 + (typed && from !== to ? text.length + 2 : 0)

  view.dispatch({
    changes: { from, to, insert: `[${text}](${address})` },
    selection: typed ? { anchor: start, head: start + (from !== to ? address.length : text.length) } : { anchor: from + text.length + address.length + 4 },
    userEvent: "input"
  })
}

function codeblock(view) {
  const { from, to } = view.state.selection.main
  const start = view.state.doc.lineAt(from).from === from ? "" : "\n\n"
  const opening = `${start}\`\`\``

  view.dispatch({
    changes: { from, to, insert: `${opening}\n${view.state.sliceDoc(from, to)}\n\`\`\`\n` },
    selection: { anchor: from + opening.length }, // Ready for the language, such as ruby
    userEvent: "input"
  })
}
