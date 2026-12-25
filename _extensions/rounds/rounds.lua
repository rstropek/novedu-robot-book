--[[
  rounds.lua: Quarto *filter* for exercises that are worked through in rounds.

  Badges repeat the marks of the annotated picture inside the text:

      [A]{.mark-given}   already there, in the files the student copies
      [1]{.mark-todo}    built by the student's own code

  Hints stay closed on the web until the student clicks them:

      ::: {.hint title="Round 3: The x never shows up"}
      ...
      :::

  Paper has nothing to click, so in the PDF the hints are taken out of the
  rounds and printed together where the exercise says:

      ::: {.print-hints}
      :::

  An exercise with hints but without that marker aborts the PDF render, because
  its hints would silently be missing or land in the next exercise.
--]]

local script_dir = PANDOC_SCRIPT_FILE:gsub("[^/\\]+$", "")
local pdf = quarto.doc.is_format("pdf")
local collected = pandoc.Blocks({})

local PDF_HEADER = [[
\definecolor{markgiven}{HTML}{1F5FA8}
\definecolor{marktodo}{HTML}{C2410C}
\newcommand{\ddpmark}[2]{\texorpdfstring{\colorbox{#1}{\textcolor{white}{\sffamily\bfseries\footnotesize #2}}}{#2}}
]]

local MARKS = { ["mark-given"] = "markgiven", ["mark-todo"] = "marktodo" }

local added = false
local function ensure_styles()
  if added then return end
  added = true
  if pdf then
    quarto.doc.include_text("in-header", PDF_HEADER)
  elseif quarto.doc.is_format("html") then
    quarto.doc.add_html_dependency({
      name = "quarto-rounds",
      version = "1.0.0",
      stylesheets = { script_dir .. "rounds.css" },
    })
  end
end

local function mark(span)
  for class, color in pairs(MARKS) do
    if span.classes:includes(class) then
      ensure_styles()
      if pdf then
        return pandoc.RawInline("latex",
          "\\ddpmark{" .. color .. "}{" .. pandoc.utils.stringify(span) .. "}")
      end
    end
  end
end

local function hints(div)
  if div.classes:includes("hint") then
    local title = div.attributes["title"] or ""
    if title == "" then error("rounds: a hint needs a title", 0) end
    if pdf then
      collected:insert(pandoc.Para({ pandoc.Strong(pandoc.Str(title)) }))
      collected:extend(div.content)
      return {}
    end
    return quarto.Callout({ type = "tip", title = title, content = div.content, collapse = true })
  end

  if div.classes:includes("print-hints") then
    if not pdf then return {} end
    local content = collected
    collected = pandoc.Blocks({})
    return quarto.Callout({ type = "tip", title = "Hints, for when you are stuck", content = content })
  end
end

local function check()
  if #collected > 0 then
    error("rounds: hints without a ::: {.print-hints} marker after them", 0)
  end
end

return {
  { Span = mark },
  { traverse = "topdown", Div = hints },
  { Pandoc = check },
}
