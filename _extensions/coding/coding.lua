--[[
  coding.lua — Quarto *shortcode* for linking to a coding activity on Novedu.

  Usage in a chapter:

      {{< coding <key> [title="..."] >}}

  Renders a compact callout (like a Quarto `callout-caution`) that sends the reader to the
  page of the activity. The page shows how to connect the coding agent Pi. The agent's
  instructions live in a YAML activity file (e.g.
  0030-advanced/0010-typescript-on-your-computer-coding.yaml); the book only links to it.

  <key> is the activity's key in the activity registry, `robot-activities.yaml`, NOT an
  activity code. The key is resolved in the same way as in _extensions/tutor/tutor.lua: a
  key with no entry in the lock file is a hard render error, and an empty code means that
  the activity has no address yet, so the box says that the teacher has the link.

  The extension comes from the Creative Coding 2 book.
--]]

local script_dir = PANDOC_SCRIPT_FILE:gsub("[^/\\]+$", "")

-- Add the extension's CSS to HTML output exactly once per document.
local css_added = false
local function ensure_css()
  if not css_added and quarto.doc.is_format("html") then
    quarto.doc.add_html_dependency({
      name = "quarto-coding",
      version = "1.0.0",
      stylesheets = { script_dir .. "coding.css" },
    })
    css_added = true
  end
end

-- ── print-friendly links (PDF only) ─────────────────────────────────────────
--
-- On screen the callout's button is clickable, so nobody ever reads the address
-- behind it. On paper that button is dead: a printed handout leaves the reader
-- with nothing but the ink on the page. For PDF output the callout therefore
-- also carries a QR code (for a phone) and the full address in print (for a
-- keyboard).
--
-- The same block sits in _extensions/robot/robot.lua, _extensions/quiz/quiz.lua, and
-- _extensions/tutor/tutor.lua. Change
-- one, change the others. The LaTeX half guards itself with \ifdefined, so all of them can
-- add it to the same document.

local PRINT_LINK_HEADER = [[
\ifdefined\ddplinkrow\else
  \usepackage{iftex}
  \usepackage{qrcode}   % draws QR codes in pure TeX — no external tool needed
  \usepackage{needspace} % keeps a compact link card away from a page boundary
  \newsavebox{\ddpqrbox}
  \newlength{\ddpqrsize}\setlength{\ddpqrsize}{3cm}
  % A monospace face for printed addresses. Inconsolata's zero is slashed, so a
  % reader cannot mistake 0 for O, and 1, l, and I stay apart too. Only this one
  % macro switches to it; code listings keep the book's usual typewriter font.
  \ifPDFTeX
    \newcommand{\ddpurlfont}{\fontencoding{T1}\fontfamily{zi4}\selectfont}
  \else
    \usepackage{fontspec}
    \newfontfamily{\ddpurlfont}{inconsolata}
  \fi
  % A long address has to wrap. The Lua side decides where: \allowbreak at the
  % places a reader can follow, \ddpurlbrk everywhere else, whose penalty makes
  % TeX break there only when nothing else fits. No hyphen is ever inserted, so
  % what stands on the page is exactly what you type.
  \newcommand{\ddpurlbrk}{\penalty700\relax}
  % One row inside the callout: QR code on the left, caption and address right.
  \newcommand{\ddplinkrow}[1]{%
    % \nopagebreak keeps the row with the call-to-action above it: a callout
    % that breaks between the two would leave an orphaned QR code on the next
    % page.
    \par\nopagebreak\smallskip\noindent
    \begin{minipage}[c]{\ddpqrsize}\usebox{\ddpqrbox}\end{minipage}%
    \hfill
    \begin{minipage}[c]{\dimexpr\linewidth-\ddpqrsize-1em\relax}%
      \raggedright\footnotesize
      Scan the code, or type this address into your browser:\par
      \smallskip
      {\ddpurlfont\small #1\par}%
    \end{minipage}%
    \par\smallskip}
\fi
]]

-- Characters that LaTeX would otherwise read as markup.
local LATEX_ESCAPE = {
  ["\\"] = "\\textbackslash{}", ["{"] = "\\{",  ["}"] = "\\}",
  ["$"]  = "\\$",               ["&"] = "\\&",  ["#"] = "\\#",
  ["%"]  = "\\%",               ["_"] = "\\_",
  ["~"]  = "\\textasciitilde{}", ["^"] = "\\textasciicircum{}",
}

-- Where a long address may wrap. A wrap must never change what the reader
-- types, which rules out the obvious choices:
--   * break AFTER "/", "?", "&" or "=" — a line ending in one of those is
--     plainly part of the address;
--   * break BEFORE "-", "." and friends — a line ending in a hyphen looks like
--     a hyphenation the printer added, and the reader drops it;
--   * never break inside "://", because a line ending in "https:/" reads as a
--     single slash.
-- Anywhere else a break is allowed but expensive (see \ddpurlbrk), so TeX takes
-- one only when nothing else fits. Such a break adds no character at all and so
-- cannot be misread.
local BREAK_AFTER = { ["/"] = true, ["?"] = true, ["&"] = true, ["="] = true }
local BREAK_BEFORE = {
  ["-"] = true, ["."] = true, ["_"] = true, ["~"] = true, [":"] = true,
  [","] = true, ["+"] = true, ["#"] = true, ["%"] = true,
}

-- Turn a URL into LaTeX that is safe to typeset and wraps at readable places.
local function typeset_url(url)
  local out, last = {}, #url
  for i = 1, last do
    local c, next_c = url:sub(i, i), url:sub(i + 1, i + 1)
    out[#out + 1] = LATEX_ESCAPE[c] or c
    if i == last or (c == "/" and next_c == "/") then
      -- nothing: the end of the address, or the middle of "://"
    elseif BREAK_AFTER[c] or BREAK_BEFORE[next_c] then
      out[#out + 1] = "\\allowbreak "
    else
      out[#out + 1] = "\\ddpurlbrk "
    end
  end
  return table.concat(out)
end

-- Add the LaTeX definitions above to the preamble, at most once per document.
local header_added = false
local function ensure_print_link_header()
  if not header_added then
    quarto.doc.include_text("in-header", PRINT_LINK_HEADER)
    header_added = true
  end
end

-- The QR code plus the printed address, as a block for the callout's body.
-- Returns nil for every format other than PDF: on the web the button already
-- takes the reader there, and a printed address would only add clutter.
--
-- `level` is the QR error-correction level: "L" holds the most data (use it for
-- long addresses), "M" survives more smudges (fine for short ones).
--
-- \qrcode reads its argument verbatim, so the raw URL is written straight into
-- the LaTeX — it must not be escaped. Building it inside an \lrbox keeps that
-- verbatim reading intact and lets \ddplinkrow place the finished box.
local function print_link_block(url, level)
  if not quarto.doc.is_format("pdf") then return nil end
  ensure_print_link_header()
  return pandoc.RawBlock("latex", table.concat({
    "\\begin{lrbox}{\\ddpqrbox}\\qrcode*[height=\\ddpqrsize,level=", level, "]{",
    url, "}\\end{lrbox}\n",
    "\\ddplinkrow{", typeset_url(url), "}",
  }))
end

-- Quarto renders callouts as breakable tcolorboxes in PDF output. A compact
-- QR card that lands exactly at the bottom of a page can leave XeLaTeX's color
-- state unbalanced after the page break, which makes later body text invisible.
-- Reserve a little more room than the tallest link card needs so the complete
-- card moves to the next page instead of touching or crossing the boundary.
local function keep_print_card_together(callout)
  if quarto.doc.is_format("pdf") then
    return pandoc.Blocks({
      pandoc.RawBlock("latex", "\\Needspace{5.5cm}"),
      callout,
    })
  end
  return callout
end

-- The label of a callout's call-to-action link. The ▶ character has no glyph in
-- the PDF's text font and would silently vanish there, so the PDF gets LaTeX's
-- own triangle instead.
local function cta_label(text)
  if quarto.doc.is_format("pdf") then
    return { pandoc.RawInline("latex", "$\\blacktriangleright$~"), pandoc.Str(text) }
  end
  return { pandoc.Str("▶ " .. text) }
end

-- Read the configurable Novedu base URL from document metadata
-- (`novedu-base-url` in _quarto.yml). Returns nil when unset/empty so callers
-- can degrade gracefully. Trailing slashes are trimmed so we can safely
-- append "/<code>".
local function novedu_base(meta)
  local v = meta and meta["novedu-base-url"]
  if not v then return nil end
  local s = pandoc.utils.stringify(v)
  if s == "" then return nil end
  return (s:gsub("/+$", ""))
end

-- Resolve a registry key to the activity code Novedu minted for it, using the
-- `activity-codes` map that robot-activities.lock.yaml contributes to the document
-- metadata (metadata-files in _quarto.yml).
--
-- An unresolvable key ABORTS the render instead of rendering a marker: the whole
-- point of keys is that a chapter can never link to a code that is not there, and
-- a bold marker in a 200-page PDF is easy to miss. `error(msg, 0)` drops the Lua
-- position prefix so the reader sees just the instruction.
local function activity_code(meta, key)
  local map = meta and meta["activity-codes"]
  if not map then
    error(
      "coding shortcode: no `activity-codes` metadata. Check that _quarto.yml lists "
        .. "robot-activities.lock.yaml under metadata-files, and that the file exists "
        .. "(regenerate it with: novedu-cli codes sync robot-activities.yaml).",
      0
    )
  end
  local entry = map[key]
  if not entry then
    error(
      "coding shortcode: unknown activity key '" .. key .. "'. Add it to "
        .. "robot-activities.yaml, run `novedu-cli codes sync robot-activities.yaml`, "
        .. "and commit the regenerated robot-activities.lock.yaml.",
      0
    )
  end
  return pandoc.utils.stringify(entry)
end

-- The text of the box. The second paragraph is there because the key request carries the
-- student's name, and they should read that before they click.
local BODY_TEXT = "The page shows how to connect Pi, a coding agent for your terminal, "
  .. "to this activity. You need your school account."
local ATTRIBUTION_TEXT = "Your teacher sees that you use the activity, but not what you "
  .. "write to the agent."
local CTA_TEXT = "Open the coding activity on app.novedu.at"

local function coding(args, kwargs, meta)
  if not args[1] then
    return pandoc.Para(pandoc.Strong("[coding: no activity key given]"))
  end
  local key = pandoc.utils.stringify(args[1])

  local base = novedu_base(meta)
  if not base then
    return pandoc.Para(pandoc.Strong("[coding: novedu-base-url not set]"))
  end

  local code = activity_code(meta, key)

  ensure_css()

  local title = kwargs["title"] and pandoc.utils.stringify(kwargs["title"]) or ""
  if title == "" then title = "Your coding agent" end

  local content = {
    pandoc.Para(pandoc.Str(BODY_TEXT)),
    pandoc.Para(pandoc.Str(ATTRIBUTION_TEXT)),
  }

  -- Not on Novedu yet.
  if code == "" then
    content[1] = pandoc.Para(pandoc.Str(BODY_TEXT .. " Your teacher gives you the link."))
    return quarto.Callout({ type = "caution", title = title, content = content })
  end

  local url = base .. "/" .. code
  content[#content + 1] = pandoc.Div(
    pandoc.Para(pandoc.Link(cta_label(CTA_TEXT), url)),
    pandoc.Attr("", { "coding-cta" })
  )

  -- In print the button is dead, so the PDF also gets a QR code and the address.
  content[#content + 1] = print_link_block(url, "M")

  -- Amber keeps this box apart from the tutor (green) and the quiz (blue).
  return keep_print_card_together(quarto.Callout({
    type = "caution",
    title = title,
    content = content,
  }))
end

return { ["coding"] = coding }
