-- The glossary. Every definition lives in book_sections/glossary.qmd and nowhere else. This filter reads it from there and
-- 1. fills an empty :::glossary box with the words that list that chapter,
-- 2. sets out the glossary page, A to Z,
-- 3. finds each use of a word in the text, so that resting on it shows the definition (web only; assets/glossary.html shows it).

local SOURCE = "book_sections/glossary.qmd"
-- no pop-ups on these pages, in these boxes, or under these headings (a pop-up could give away an answer)
local NO_POPUP_PAGES = {"index.qmd", "study_guide.qmd", "study_guide_exam2.qmd", "references.qmd", "games/games.qmd", "book_sections/installing_R.qmd"}
local NO_POPUP_BOXES = {"exercises", "webex-check", "tutor", "hidden"}
local NO_POPUP_HEADINGS = {"^practice questions?$", "^quiz$"}

local str = pandoc.utils.stringify
local web = quarto.doc.is_format("html")
local root = quarto.project.directory or "."
local function slashes(p) return (p:gsub("\\", "/")) end
local here = slashes(pandoc.path.make_relative(quarto.doc.input_file, root))            -- this page, e.g. book_sections/sampling/sampling.qmd
local function link_to(page) return slashes(pandoc.path.make_relative(page, pandoc.path.directory(here), true)) end
local function read(path)
  local f = io.open(pandoc.path.join({root, path}), "r")
  if not f then return end
  local text = f:read("a"); f:close(); return text
end
local function has(el, names)
  for _, n in ipairs(names) do if el.classes:includes(n) then return true end end
end

-- ---- which chapter each page belongs to: 8, 12, X5, or the title of a page with no number. From the web book's list of pages and their titles ----
local chapter_of, chapters = {}, {}
do
  local now
  for line in (read("_quarto-web.yml") or ""):gmatch("[^\n]+") do
    local gap, part, page = line:match("^(%s*)%-%s*(p?a?r?t?:?)%s*(%S+%.qmd)")
    if page then
      if part == "part:" or #gap <= 4 then
        local title = (("\n" .. (read(page) or "")):match("\n#+%s+([^\n{]+)") or ""):gsub("%s+$", "")
        local number = title:match("^(%w+)%.%s")
        now = (number or title):upper()
        if now ~= "" and not chapters[now] then chapters[now] = {page = page, title = title, number = number} end
      end
      if now then chapter_of[page] = now end
    end
  end
end

-- ---- the words, from the glossary page ----
local function split(s)
  local out = {}
  for x in s:gmatch("[^,]+") do x = x:gsub("^%s+", ""):gsub("%s+$", ""); if x ~= "" then out[#out + 1] = x end end
  return out
end
local symbols = {}                                             -- words that are math, like $R^2$
local function note_symbols(x) pandoc.Inlines(x):walk({Math = function(m) symbols[m.text] = true end}) end
-- takes the "also: ..." and "chapters: ..." lines off the top of a paragraph; what is left is definition
local function take_settings(para, word)
  local x = para.content
  while #x > 0 do
    local stop = 1
    while x[stop] and x[stop].t ~= "SoftBreak" and x[stop].t ~= "LineBreak" do stop = stop + 1 end
    local line = pandoc.Inlines({table.unpack(x, 1, stop - 1)})
    local key, value = str(line):match("^%s*(%a+):%s*(.*)$")
    key = key and key:lower()
    if key == "chapters" or key == "chapter" then
      for _, c in ipairs(split(value:upper())) do
        if chapters[c] then table.insert(word.chapters, c) else for n in c:gsub("AND", " "):gmatch("%w+") do table.insert(word.chapters, n) end end
      end
    elseif key == "popups" then                                -- no, or: 2, XY (only there), or: not X2 (everywhere but there)
      local v = value:upper()
      word.popups = {none = v:match("^NO%f[%W]") ~= nil, but = v:match("^NOT%f[%W]") ~= nil}
      for c in v:gsub("^NOT%s", ""):gmatch("%w+") do word.popups[c] = true end
    elseif key == "also" or key == "except" then word[key] = split(value); note_symbols(line)
    elseif key ~= "draft" then break end
    for _ = 1, math.min(stop, #x) do x:remove(1) end
  end
  if #x > 0 then return pandoc.Para(x) end
end
local function words_in(blocks)
  local intro, words, now = pandoc.Blocks({}), {}, nil
  for _, b in ipairs(blocks) do
    if b.t == "Header" and b.level == 2 then
      local name = str(b.content); note_symbols(b.content)
      now = {word = b.content, name = name, id = name:lower():gsub("[^%w]+", "-"):gsub("^%-", ""):gsub("%-$", ""), also = {}, except = {}, chapters = {}, meaning = pandoc.Blocks({})}
      words[#words + 1] = now
    elseif not now then
      if not (b.t == "RawBlock" and b.text:match("^<!%-%-")) then intro:insert(b) end         -- the notes on how the page works
    else
      if b.t == "Para" and #now.meaning == 0 then b = take_settings(b, now) end
      if b then now.meaning:insert(b) end
    end
  end
  table.sort(words, function(a, b) return a.name:lower() < b.name:lower() end)
  return words, intro
end
local words = words_in(pandoc.read(read(SOURCE) or "", "markdown").blocks)
local by_id = {}
for _, w in ipairs(words) do
  if by_id[w.id] then io.stderr:write("GLOSSARY CHECK: ", w.name, " is defined twice\n") end
  by_id[w.id] = w
end
local function fresh(w) return pandoc.Blocks(w.meaning:map(function(b) return b:clone() end)) end

-- ---- finding the words in a stretch of text ----
-- the same text in lower case, with spaces for hyphens and dashes and no curly quotes, and where each letter came from
local function plain(s)
  local out, from, i = {}, {}, 1
  while i <= #s do
    local three = s:sub(i, i + 2)
    if three == "“" or three == "”" then i = i + 3
    elseif three == "–" then out[#out + 1] = " "; from[#out] = i; i = i + 3
    else
      local c = s:sub(i, i)
      out[#out + 1] = c == "-" and " " or c:lower(); from[#out] = i; i = i + 1
    end
  end
  return table.concat(out), from
end
local forms, except = {}, {}                                   -- forms: every way to write a word, by its first two letters
local function add_form(text, id)
  local p = plain(text)
  local f = {text = p, id = id, exact = text:match("^%u%u+$") and text or nil}          -- capitals only (SE, NHST): match the capitals
  local k = p:sub(1, 2)
  forms[k] = forms[k] or {}; table.insert(forms[k], f)
end
local function pops_up(w)                                      -- on this page?
  local p = w.popups
  return not p or not p.none and (p[chapter_of[here] or ""] or false) ~= p.but
end
for _, w in ipairs(words) do
  if pops_up(w) then
    add_form(w.name, w.id)
    for _, a in ipairs(w.also) do add_form(a, w.id) end
  end
  except[w.id] = {}
  for _, x in ipairs(w.except) do table.insert(except[w.id], (plain(x))) end
end
for _, list in pairs(forms) do table.sort(list, function(a, b) return #a.text > #b.text end) end          -- longest first: "sampling error" before "sampling"

local function letter(s, i)                                    -- is there a letter (or a joining hyphen) here?
  local c = s:byte(i)
  if not c then return false end
  if c < 128 then return s:sub(i, i):match("[%w_%-]") ~= nil end
  while i > 1 and c >= 0x80 and c < 0xC0 do i = i - 1; c = s:byte(i) end
  return c >= 0xC3 and c ~= 0xE2                               -- 0xE2: curly quotes and dashes
end
local function ends(s, i)                                      -- "sample." and "sample's" end a word; "samples" and "sample-based" don't
  if s:sub(i + 1, i + 1) == "-" then return not letter(s, i + 2) end
  return not letter(s, i + 1)
end
local function find(s, skip)
  local p, from = plain(s)
  local hits, i = {}, 1
  while i <= #p do
    local hit
    if not letter(s, from[i] - 1) then
      for _, f in ipairs(forms[p:sub(i, i + 1)] or {}) do
        local j = i + #f.text - 1
        if f.id ~= skip and p:sub(i, j) == f.text and (not f.exact or s:sub(from[i], from[j]) == f.exact) then
          if not ends(s, from[j]) then
            if p:sub(j + 1, j + 1) == "s" and ends(s, from[j + 1]) then j = j + 1
            elseif p:sub(j + 1, j + 2) == "es" and ends(s, from[j + 2]) then j = j + 2
            else j = nil end
          end
          for _, x in ipairs(j and except[f.id] or {}) do      -- "this means that ..."
            local a = p:find(x, math.max(1, i + #f.text - #x), true)
            local last = a and a + #x - 1                      -- "minor adjustment" also covers "minor adjustments", but "means a" is not "means are"
            if a and a <= i and not letter(p, a - 1) and (last <= j or not letter(p, last + 1)) then j = nil; break end
          end
          if j then
            local a = from[i]
            if s:sub(a, from[j]):find("”", 1, true) and s:sub(a - 3, a - 1) == "“" then a = a - 3 end          -- “volunteer” bias
            hit = {from = a, to = from[j], id = f.id, last = j}; break
          end
        end
      end
    end
    if hit then hits[#hits + 1] = hit; i = hit.last + 1 else i = i + 1 end
  end
  return hits
end

-- ---- marking them ----
local marks = {}                                               -- every marked word on the page: {id, rank}. Rank 1 is ordinary text, 2 captions and asides, 3 learning goals, 9 definitions
local log
local function mark_run(run, ctx, out)
  local s = ""
  for _, x in ipairs(run) do s = s .. (x.text or " ") end
  local hits, h, pos, inner = find(s, ctx.skip), 1, 1, pandoc.Inlines({})
  for _, x in ipairs(run) do
    local t = x.text or " "
    local a, k = pos, 1
    while k <= #t do
      local hit, at, stop = hits[h], a + k - 1, #t
      local inside = hit and at >= hit.from
      if hit then stop = math.min(#t, (inside and hit.to or hit.from - 1) - a + 1) end
      local piece = x.t == "Str" and pandoc.Str(t:sub(k, stop)) or x
      if inside then
        inner:insert(piece)
        if a + stop - 1 == hit.to then
          marks[#marks + 1] = {id = hit.id, rank = ctx.rank}
          if log then log:write(here, "\t", hit.id, "\t", ctx.rank, "\t", s:sub(math.max(1, hit.from - 60), hit.from - 1), "[[", s:sub(hit.from, hit.to), "]]", s:sub(hit.to + 1, hit.to + 60), "\n") end
          out:insert(pandoc.Span(inner, pandoc.Attr("", {"glossary-word"}, {word = hit.id, n = tostring(#marks)})))
          inner, h = pandoc.Inlines({}), h + 1
        end
      else out:insert(piece) end
      k = stop + 1
    end
    pos = pos + #t
  end
end

local TEXT = {Str = true, Space = true, SoftBreak = true}
local CONTAINERS = {Emph = true, Strong = true, Strikeout = true, Underline = true, SmallCaps = true, Superscript = true, Subscript = true, Span = true}
local mark_block, mark_blocks
local function mark_inlines(list, ctx)                         -- links, code, citations and other math stay as they are
  local flat = pandoc.Inlines({})
  for _, x in ipairs(list) do
    if x.t == "Quoted" then
      local double = x.quotetype == "DoubleQuote"
      flat:insert(pandoc.Str(double and "“" or "‘")); flat:extend(x.content); flat:insert(pandoc.Str(double and "”" or "’"))
    else flat:insert(x) end
  end
  local out, run = pandoc.Inlines({}), {}
  for _, x in ipairs(flat) do
    if TEXT[x.t] or x.t == "Math" and symbols[x.text] then run[#run + 1] = x
    else
      if #run > 0 then mark_run(run, ctx, out); run = {} end
      if x.t == "Span" and x.classes:includes("no-popup") then            -- [mean]{.no-popup}: not in this spot
      elseif CONTAINERS[x.t] then x.content = mark_inlines(x.content, ctx)
      elseif x.t == "Image" then x.caption = mark_inlines(x.caption, {rank = 2, skip = ctx.skip})
      elseif x.t == "Note" then x.content = mark_blocks(x.content, ctx) end
      out:insert(x)
    end
  end
  if #run > 0 then mark_run(run, ctx, out) end
  return out
end
local function mark_captions(div)                              -- a chunk's figures and tables: only the captions
  return div:walk({Div = function(d)
    if d.attributes.__quarto_custom_type == "FloatRefTarget" then d.content[#d.content] = mark_block(d.content[#d.content], {rank = 2}); return d, false end
  end, traverse = "topdown"})
end
function mark_block(b, ctx)
  if b.t == "Para" or b.t == "Plain" then b.content = mark_inlines(b.content, ctx)
  elseif b.t == "BlockQuote" then b.content = mark_blocks(b.content, ctx)
  elseif b.t == "BulletList" or b.t == "OrderedList" then
    local items = b.content
    for i, item in ipairs(items) do items[i] = mark_blocks(item, ctx) end
    b.content = items
  elseif b.t == "Table" then
    return b:walk({Plain = function(p) p.content = mark_inlines(p.content, {rank = 2}); return p end})
  elseif b.t == "Div" and not has(b, NO_POPUP_BOXES) then
    local kind, rank = b.attributes.__quarto_custom_type, ctx.rank
    if b.classes:includes("cell") then return mark_captions(b) end
    if kind == "Callout" or kind == "Tabset" then              -- not their titles, which are buttons: a callout is title, text; tabs are text, title, text, title
      for i = kind == "Callout" and 2 or 1, #b.content, 2 do b.content[i] = mark_block(b.content[i], ctx) end
      return b
    end
    if kind == "FloatRefTarget" or has(b, {"aside", "column-margin"}) then rank = math.max(rank, 2) end
    if b.classes:includes("motivation") then rank = 3 end      -- the learning goals
    b.content = mark_blocks(b.content, {rank = rank, skip = ctx.skip})
  end
  return b
end
local function questions(header)                               -- "Practice Questions"
  local title = str(header.content):lower()
  for _, x in ipairs(NO_POPUP_HEADINGS) do if title:match(x) then return true end end
end
function mark_blocks(list, ctx)
  local out, off, button = pandoc.Blocks({}), nil, false       -- off: the level of a heading whose section is left alone. button: inside <button>, from hide()
  for _, b in ipairs(list) do
    if b.t == "Header" and (not off or b.level <= off) then off = questions(b) and b.level or nil end
    if b.t == "RawBlock" and b.text:find("</?button") then button = not b.text:find("</button") end
    out:insert((off or button) and b or mark_block(b, ctx))
  end
  return out
end

-- ---- a list of words: the box at the end of a chapter, and the glossary page ----
local popups = web
for _, page in ipairs(NO_POPUP_PAGES) do if here == page then popups = false end end
local function entry(w, tail, quiet)                           -- "**Word:** meaning"
  local blocks = fresh(w)
  if popups and not quiet then blocks = mark_blocks(blocks, {rank = 9, skip = w.id}) end
  local head = pandoc.Inlines({pandoc.Strong(w.word .. pandoc.Inlines({pandoc.Str(":")})), pandoc.Space()})
  if blocks[1] and (blocks[1].t == "Para" or blocks[1].t == "Plain") then blocks[1].content = head .. blocks[1].content
  else blocks:insert(1, pandoc.Para(head)) end
  if tail then
    local last = blocks[#blocks]
    if last.t == "Para" or last.t == "Plain" then last.content:extend(tail); else blocks:insert(pandoc.Para(tail)) end
  end
  return blocks
end
local function where(w)                                        -- "Types of Variables, Chapters 8, 12", with links
  if #w.chapters == 0 then return end
  local out, numbers = pandoc.Inlines({}), 0
  for _, c in ipairs(w.chapters) do
    if not chapters[c] then io.stderr:write("GLOSSARY CHECK: there is no chapter ", c, " (see ", w.name, ")\n") end
    if not chapters[c] or chapters[c].number then numbers = numbers + 1 end
  end
  local say = numbers == 1 and "Chapter\u{a0}" or "Chapters\u{a0}"
  for i, c in ipairs(w.chapters) do
    local ch = chapters[c] or {number = c}
    if i > 1 then out:extend({pandoc.Str(","), pandoc.Space()}) end
    if ch.number then out:insert(pandoc.Str(say)); say = "" end
    out:insert(ch.page and web and pandoc.Link(ch.number or ch.title, link_to(ch.page), ch.title) or pandoc.Str(ch.number or ch.title))
  end
  if not web then out:insert(1, pandoc.RawInline("typst", "#text(fill: luma(105))[")); out:insert(pandoc.RawInline("typst", "]")) end
  return pandoc.Inlines({pandoc.Space(), pandoc.Span(out, pandoc.Attr("", {"glossary-chapters"}))})
end

local function chapter_box(div, chapter)
  for _, b in ipairs(div.content) do if b.t ~= "RawBlock" then return div end end       -- not empty: a glossary written in the chapter
  div.content = pandoc.Blocks({})
  for _, w in ipairs(words) do
    for _, c in ipairs(w.chapters) do if c == chapter then div.content:extend(entry(w)); break end end
  end
  if web then div.content:extend(pandoc.read("Words from every chapter: [Glossary](" .. link_to(SOURCE) .. ")", "markdown").blocks) end
  return div
end
local function glossary_page(blocks)
  local list, out = words_in(blocks)
  if web then
    local letter_now
    for _, w in ipairs(list) do
      local l = w.name:sub(1, 1):upper()
      if l ~= letter_now then letter_now = l; out:insert(pandoc.Header(2, l, pandoc.Attr("glossary-" .. l:lower(), {"unnumbered"}))) end
      out:insert(pandoc.Div(entry(by_id[w.id], where(w)), pandoc.Attr("word-" .. w.id, {"glossary-entry"}, {names = table.concat({w.name, table.unpack(w.also)}, ", ")})))      -- names: for the page's search box
    end
  else
    local all = pandoc.Blocks({})
    for _, w in ipairs(list) do all:extend(entry(by_id[w.id], where(w))) end
    return pandoc.Blocks({pandoc.Div(all, pandoc.Attr("", {"back-glossary"}))})        -- no "rest your mouse on" on paper
  end
  return out
end
-- a web page is one page of the book; the print book is one long document, so its headings say which chapter we are in
local function fill(blocks)
  if here == SOURCE and web then return glossary_page(blocks) end
  local out, chapter, i = pandoc.Blocks({}), chapter_of[here], 1
  while i <= #blocks do
    local b = blocks[i]
    if b.t == "Header" then
      local title = str(b.content)
      local c = (title:match("^(%w+)%.%d*%s") or not web and b.level == 1 and title or ""):upper()         -- "8. Intro to Sampling", "8.6 Sampling summary", "Types of Variables"
      if chapters[c] then chapter = c end
    end
    if b.t == "Div" and b.classes:includes("glossary") then b = chapter_box(b, chapter) end
    out:insert(b); i = i + 1
    if b.t == "Header" and b.identifier == "glossary" then
      local page = pandoc.Blocks({})
      while blocks[i] and not (blocks[i].t == "Header" and blocks[i].level == 1) and not (blocks[i].t == "RawBlock" and blocks[i].text:match("quarto%-file%-metadata")) do
        page:insert(blocks[i]); i = i + 1
      end
      out:extend(glossary_page(page))
    end
  end
  return out
end

-- ---- the page ----
function Pandoc(doc)
  local logfile = os.getenv("GLOSSARY_LOG")                    -- a list of every marked word, to check by eye
  if logfile then log = io.open(logfile, "a") end
  if popups and here ~= SOURCE then doc.blocks = mark_blocks(doc.blocks, {rank = 1}) end
  doc.blocks = fill(doc.blocks)
  if log then log:close() end
  if #marks == 0 then return doc end

  -- a faint underline on the first use of each word: in the ordinary text if it is there, otherwise in a caption, otherwise in the learning goals
  local first, used = {}, {}
  for n, m in ipairs(marks) do
    if not used[m.id] then used[m.id] = true; used[#used + 1] = m.id end
    if m.rank < 9 and (not first[m.id] or m.rank < marks[first[m.id]].rank) then first[m.id] = n end
  end
  doc.blocks = doc.blocks:walk({Span = function(s)
    if not s.classes:includes("glossary-word") then return end
    if first[s.attributes.word] == tonumber(s.attributes.n) then s.classes:insert("first"); s.attributes.tabindex = "0" end
    s.attributes.n = nil
    return s
  end})

  -- their definitions, once each, after the page's text
  local html = {'<div id="glossary-meanings" hidden>'}
  for _, id in ipairs(used) do
    html[#html + 1] = '<div data-word="' .. id .. '">' .. pandoc.write(pandoc.Pandoc(entry(by_id[id], nil, true)), "html", pandoc.WriterOptions({html_math_method = "mathml"})) .. "</div>"
  end
  html[#html + 1] = "</div>"
  quarto.doc.include_text("after-body", table.concat(html, "\n"))
  return doc
end
