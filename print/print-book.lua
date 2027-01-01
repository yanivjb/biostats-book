-- Print edition (main book). Runs only with --profile print.
-- 1. Turns the web "sticky note" boxes into coloured boxes in the PDF.
-- 2. Removes web-only material: practice questions (they move to the activity
--    book), chatbot tutors, "alternative formats" lines, games embeds. Chapter
--    summaries also lose their glossary (it is at the back), R functions and R packages.
-- 3. Removes emoji (print fonts lack them) and references to figures that are
--    dropped from print (listed in print/figures.yml).
-- 4. Numbers figures, tables and equations as on the website (assets/label-numbers.lua). Where print has
--    left a figure out, the next caption says so.
-- 5. Turns asides into footnotes, and sets QR codes beside the text they go with.
--    Nothing is printed in the margin.

-- web boxes -> print components (defined in print/typst/typst-show.typ)
local NOTES = {note = "#note[", fyi = "#note[", protip = "#note[", learnmore = "#note[", warning = "#note(warning: true)["}
local DEFS = {glossary = true, functions = true, packages = true}
local DROP_DIVS = {tutor = true, games = true, answers = true, online = true}

local dropped, skip_video, by_video, online = {}, {}, {}, {}
local function load_drops()
  local f = io.open("print/figures.yml", "r")
  if not f then return end
  local section
  for line in f:lines() do
    section = line:match("^([%w%-]+):") or section
    local lab = line:match("^%s*%-%s*([%w%-_]+)")
    if lab and (section == "drop" or section == "qr-instead") then dropped[lab] = true end
    if lab and section == "skip-video" then skip_video[lab] = true end
    if lab and section == "qr-instead" then by_video[lab] = true end
    if section == "online" then local id, what = line:match("^%s+([%w%-_]+):%s*(.-)%s*$"); if id then online[id] = what end end
  end
  f:close()
end
load_drops()

-- section/figure id -> web page, for links to chapters that are not in print
local SITE, pages, here = "https://yanivjb.github.io/biostats-book/", {}, {}
do
  local f = io.open("print/ids.tsv", "r")
  if f then for line in f:lines() do local id, pg = line:match("^(%S+)\t(%S+)"); if id then pages[id] = pg end end; f:close() end
end
local function exists(path) local f = io.open(path, "r"); if f then f:close(); return true end end

local where, page_labels = dofile("assets/label-numbers.lua").labels_in("_quarto-print.yml", ".")      -- the website's numbers
local function number(id) return where[id] and where[id].number end
local function online_at(id) return SITE .. (pages[id] or where[id] and where[id].page:gsub("%.qmd$", ".html") or "") .. "#" .. id end

local function T(x) return pandoc.RawBlock("typst", x) end
local place_qr                                                              -- defined below
local function has_image(b) local yes = false; b:walk({Image = function() yes = true end}); return yes end
local function plain_image(b)                                               -- a picture with no caption to put a QR code beside
  local plain = has_image(b)
  b:walk({Image = function(i) if #i.caption > 0 or i.identifier ~= "" then plain = false end end, Figure = function() plain = false end,
    Div = function(d) if d.identifier ~= "" or d.attributes.__quarto_custom then plain = false end end})
  return plain
end
-- notes: lists don't break in awkward places
local function note(div, open)
  div = div:walk({Header = function(h) return {T("#note-title["), pandoc.Plain(h.content), T("]")} end})
  div.content = place_qr(div.content)
  local short = #pandoc.utils.stringify(div) < 1300 and not has_image(div)                        -- short notes stay on one page
  div.content = div.content:map(function(b) if has_image(b) then return pandoc.Div({T("#in-place["), b, T("]")}) end; return b end)
  local out = pandoc.List({T(short and open:gsub("^#note%(?(.-)%)?%[$", function(a) return "#note(" .. (a ~= "" and a .. ", " or "") .. "whole: true)[" end) or open)})
  for _, b in ipairs(div.content) do
    if b.t == "OrderedList" then                                           -- a page break falls between items, not inside one
      for _, item in ipairs(b.content) do table.insert(item, 1, T("#keep[")); table.insert(item, T("]")) end
      out:insert(b)
    elseif b.t == "BulletList" and #pandoc.utils.stringify(b) < 900 then out:extend({T("#keep["), b, T("]")})
    else out:insert(b) end
  end
  out:insert(T("]"))
  return out
end
-- scenario and learning goals: the opening label ("Motivating Scenario:", "Learning Goals:") goes in a left column
local function goals(div)
  local rows = {}
  local c, i = div.content, 2                                               -- "1." / bullets / "2.": the bullets belong to item 1
  while i <= #c do
    if c[i].t == "BulletList" and c[i - 1].t == "OrderedList" then
      local l = c[i - 1].content; l[#l]:insert(c[i]); c:remove(i)
      if c[i] and c[i].t == "OrderedList" then for _, item in ipairs(c[i].content) do l:insert(item) end; c:remove(i) end
    else i = i + 1 end
  end
  for _, b in ipairs(div.content) do
    local first = (b.t == "Para" or b.t == "Plain") and b.content[1]
    if first and first.t == "Strong" then
      local label, rest = pandoc.utils.stringify(first):match("^(Motivating [SsEe]%a+):%s*(.*)$")
      if not label then label, rest = pandoc.utils.stringify(first):match("^(Motivation):%s*(.*)$") end
      if not label then label, rest = pandoc.utils.stringify(first):match("^(Learning [Gg]oals?):%s*(.*)$") end
      if label then label = label:gsub(" %l", string.upper) end
      if label then
        b.content:remove(1)
        while b.content[1] and (b.content[1].t == "Space" or b.content[1].t == "SoftBreak" or b.content[1].t == "LineBreak") do b.content:remove(1) end
        if rest ~= "" then b.content:insert(1, pandoc.Str(rest)); b.content:insert(2, pandoc.Space()) end
        rows[#rows + 1] = {label = label, blocks = pandoc.List()}
      end
    elseif b.t == "BulletList" or b.t == "OrderedList" then                -- lists of whole bold sentences: plain type
      local long = false
      b:walk({Strong = function(x) if #pandoc.utils.stringify(x) > 40 then long = true end end})
      if long then b = b:walk({Strong = function(x) return x.content end}) end
    end
    if #rows == 0 then rows[1] = {label = "", blocks = pandoc.List()} end
    rows[#rows].blocks:insert(b)
  end
  local out = pandoc.List()
  for i, r in ipairs(rows) do out:insert(T((i == 1 and "#goals([" or "], [") .. r.label .. "], [")); out:extend(r.blocks) end
  out:insert(T("])"))
  return out
end
-- long code in running text or a narrow column may break after :: ( , = or an underscore
local function breakable_code(c)
  if #c.text > 16 then c.text = c.text:gsub("::", "::\226\128\139"):gsub("([%(,_=])", "%1\226\128\139"); return c end
end
-- glossary, packages, functions: "**Term**: meaning" -> two columns
local function defs(div)
  local out, entries = pandoc.List(), pandoc.List()                        -- a glossary written as paragraphs works like a list
  for _, b in ipairs(div.content) do
    if b.t == "Para" and b.content[1] and b.content[1].t == "Strong" then
      local last = entries[#entries]
      if last and last.t == "BulletList" then last.content:insert(pandoc.Blocks({b})) else entries:insert(pandoc.BulletList({pandoc.Blocks({b})})) end
    else entries:insert(b) end
  end
  for _, b in ipairs(entries) do
    if b.t == "Para" then out:extend({T("#def-text["), b, T("]")})
    elseif b.t ~= "BulletList" then out:insert(b)
    else for _, item in ipairs(b.content) do
      local inl, term, k = item[1].content, pandoc.List(), nil
      if inl[1] and (inl[1].t == "Code" or inl[1].t == "Link") then inl[1] = pandoc.Strong({inl[1]}) end
      if inl[1] and inl[1].t == "Strong" then
        local inner = pandoc.utils.stringify(inl[1])
        if inner:match(":$") then
          local c = inl[1].content; local last = c[#c]
          if last.t == "Str" then last.text = last.text:gsub(":$", "") end
          term:extend(c); k = 1
        else for j = 2, math.min(7, #inl) do
          if inl[j].t == "Str" and inl[j].text:match(":$") then
            term:extend(inl[1].content); for m = 2, j - 1 do term:insert(inl[m]) end
            local t = inl[j].text:gsub(":$", ""); if t ~= "" then term:insert(pandoc.Str(t)) end
            k = j; break
          end
        end end
        if not k then term:extend(inl[1].content); k = 1 end                -- "**Independent sample** A sample where ..."
        term = pandoc.Inlines(term):walk({Code = breakable_code})
      end
      if k then
        for _ = 1, k do inl:remove(1) end
        while inl[1] and (inl[1].t == "Space" or (inl[1].t == "Str" and inl[1].text:match("^[%-\226\128\147\148]+$"))) do inl:remove(1) end      -- "**Term** - meaning"
        out:extend({T("#def(["), pandoc.Plain(term), T("], [")}); out:extend(item); out:insert(T("])"))
      else out:extend({T("#def([], [")}); out:extend(item); out:insert(T("])")) end
    end end
  end
  return out
end

-- equations written as LaTeX blocks (\\begin{equation} ...)
local function tex_math(s)
  local env, inner = s:match("^%s*\\begin{(%a+%*?)}(.*)\\end{%a+%*?}%s*$")
  if not env then return end
  if env:match("^equation") then return inner end
  if env:match("^align") or env:match("^gather") then return "\\begin{aligned}" .. inner .. "\\end{aligned}" end
end
local function pointer(text)
  return pandoc.RawBlock("typst", "#pointer[" .. text .. "]")
end

-- web apps, games and clickable pictures written into a chapter as HTML or Shiny code
-- (print/web-only.tsv, from `web-only:` in figures.yml): a QR code, or a picture made for print
local web_only = {}
do
  local f = io.open("print/web-only.tsv", "r")
  if f then for line in f:lines() do
    local find, qr, label, pic, width, caption = line:match("^(.-)\t(.-)\t(.-)\t(.-)\t(.-)\t(.*)$")
    if find then web_only[#web_only + 1] = {find = find, qr = qr, label = label, pic = pic, width = width, caption = caption} end
  end; f:close() end
end
local function print_version(text)
  for _, w in ipairs(web_only) do if text:find(w.find, 1, true) then
    if w.pic == "" then return pandoc.Div({pandoc.Para({pandoc.Image({}, w.qr)}), pandoc.Para({pandoc.Str(w.label)})}, pandoc.Attr("", {"qr-note"})) end
    return pandoc.List({T(string.format('#web-picture("%s", %s, "%s", "%s")[', w.pic, w.width, w.qr, w.label)),
      pandoc.Plain(pandoc.utils.blocks_to_inlines(pandoc.read(w.caption, "markdown").blocks)), T("]")})
  end end
end

local main = {}
function main.HorizontalRule() return {} end   -- web section dividers are too heavy in print
function main.Div(div)
  local cls = div.classes
  local txt = pandoc.utils.stringify(div)
  if txt:match("^%s*Alternative formats") then return {} end
  if txt:match("^%s*The chapter summary has a chatbot tutor") then return {} end      -- the summaries are not in print
  if cls:includes("exercises") and div.content:find_if(function(b) return b.t == "Div" and b.classes:includes("qr-note") end) then return div.content end      -- an online form
  if cls:includes("exercises") or cls:includes("webex-check") then
    return pointer("Practice questions for this section are in the Activity Book.")
  end
  for _, c in ipairs(cls) do if c:match("^column%-") and #cls == 1 then return div.content end end                                   -- wider than the text on the web
  if cls:includes("app-answers") then return div.content end                                                                       -- the answers of the app in 9.3
  if cls:includes("cell-output-stdout") then return {} end  -- raw console output
  if cls:includes("console") then                            -- unless the plan asks for it
    div = div:walk({CodeBlock = function(c) return pandoc.RawBlock("typst", '#raw(block: true, "' .. c.text:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n") .. '")') end})
    div.content:insert(1, pandoc.RawBlock("typst", "#console[")); div.content:insert(pandoc.RawBlock("typst", "]"))
    return div.content
  end
  for c, _ in pairs(DROP_DIVS) do if cls:includes(c) then return {} end end
  if cls:includes("aside") then
    return div.content
  end
  if cls:includes("motivation") then return goals(div) end
  if (div.attributes.style or ""):match("background%-color") and #cls <= 1 and not NOTES[cls[1] or ""] and not DEFS[cls[1] or ""] then return div.content end      -- a coloured box on the web
  local big = tonumber((div.attributes.style or ""):match("font%-size:%s*([%d%.]+)em") or 0) >= 2         -- one large line, STOP
  if big then local out = pandoc.List({T("#display-line[")}); out:extend(div.content); out:insert(T("]")); return out end
  for c, open in pairs(NOTES) do if cls:includes(c) then return note(div, open) end end
  for c, _ in pairs(DEFS) do if cls:includes(c) then return defs(div) end end
  if cls:includes("model") or cls:includes("step") then     -- the scrolling figures (21.1 and chapters 8, 9 and 11): the title of a step, and its code, are a small heading
    local title = div.content:remove(1).content:map(function(x) return x.t == "Code" and pandoc.Span({pandoc.RawInline("typst", "#text(weight: 400)["), x, pandoc.RawInline("typst", "]")}) or x end)
    local out = pandoc.List({T("#subhead["), pandoc.Plain(title), T("]")}); out:extend(div.content); return out
  end
  if cls:includes("back-glossary") then local out = pandoc.List({T("#back-glossary[")}); out:extend(div.content); out:insert(T("]")); return out end
  if cls:includes("result") then
    div.content:insert(1, pandoc.RawBlock("typst", "#result[")); div.content:insert(pandoc.RawBlock("typst", "]"))
    return div.content
  end
  if cls:includes("print-table") then
    local cap, tab = nil, pandoc.List()
    for _, b in ipairs(div.content) do if b.t == "Div" and b.classes:includes("table-caption") then cap = b else tab:insert(b) end end
    local lab = div.attributes["for"]
    local out = pandoc.List({T(string.format('#captioned(num: "%s", %sstacked: %s, [', div.attributes.num, lab and "lab: <" .. lab .. ">, " or "", tostring(cls:includes("stacked"))))})
    out:insert(pandoc.Plain(pandoc.utils.blocks_to_inlines(cap.content))); out:insert(pandoc.RawBlock("typst", "], ["))
    for _, t in ipairs(tab) do if t.t == "Table" then t.classes:insert("captioned"); t.colspecs = t.colspecs:map(function(c) return {c[1], nil} end) end end      -- columns as wide as what is in them
    out:extend(tab); out:insert(pandoc.RawBlock("typst", "])"))
    return out
  end
  if cls:includes("excerpt-note") then
    return {pandoc.RawBlock("typst", "#excerpt-note["), pandoc.Plain(pandoc.utils.blocks_to_inlines(div.content)), pandoc.RawBlock("typst", "]")}
  end
  if cls:includes("grid") then
    local out, n = pandoc.List(), 0
    for _, c in ipairs(div.content) do if c.t == "Div" then
      n = n + 1; out:insert(pandoc.RawBlock("typst", n == 1 and "([" or "), ([")); out:insert(c.content:remove(1))      -- first paragraph, then the rest,
      out:insert(pandoc.RawBlock("typst", "], [")); out:extend(c.content); out:insert(pandoc.RawBlock("typst", "]"))        -- so columns line up
    end end
    out:insert(1, pandoc.RawBlock("typst", "#two-up(" .. n .. ", ")); out:insert(pandoc.RawBlock("typst", "))"))
    return out
  end
end

function main.CodeBlock(el)
  if (el.classes[1] or ""):match("shinylive") or el.text:match("^#| standalone") or el.text:match("\n#| standalone") then
    local r = print_version(el.text)
    if not r then io.stderr:write("PRINT CHECK: a web app has no `web-only:` line in figures.yml\n") end
    return r or {}
  end
end

-- a video embedded with raw HTML: QR code beside the paragraph that follows it
function main.RawBlock(el)
  if el.format == "html" then local r = print_version(el.text); if r then return r end end
  local id = el.format == "html" and el.text:match("youtube%.com/embed/([%w_%-]+)")
  local qr = id and "print/qr/video-" .. id:lower() .. ".svg"
  if qr and exists(qr) then
    return pandoc.Div({pandoc.Para({pandoc.Image({}, qr)}), pandoc.Para({pandoc.Str("Watch the video")})}, pandoc.Attr("", {"qr-note", "qr-next"}))
  end
end

function main.Link(el)
  local id = el.target:match("^#(.+)$")
  if id and not here[id] and pages[id] then el.target = SITE .. pages[id] .. "#" .. id; return el end
  if id and not here[id] then return el.content end
end

local function strip_emoji(s)
  -- remove pictographs / dingbats / variation selectors
  s = s:gsub("[\240][\159][\128-\191][\128-\191]", "")
  s = s:gsub("\226[\152-\158][\128-\191]", "")
  s = s:gsub("\239\184\143", "")
  return s
end
function main.Code(el) if el.text == "|>" then return {pandoc.RawInline("typst", "#box["), el, pandoc.RawInline("typst", "]")} end      -- the pipe stays in one piece
  if el.text:match("^[%w_%.]+:[%w_%.]+$") and #el.text > 20 then el.text = el.text:gsub(":", ":\226\128\139"); return el end end      -- locationUS:petal_colorwhite
function main.Str(el)
  local t = strip_emoji(el.text)
  if t ~= el.text then return pandoc.Str(t) end
end

-- References to figures that are not printed.
--   "(@fig-x)" or "(see @fig-x)": the whole parenthesis goes.
--   Anywhere else ("As @fig-x shows"): removing it would break the sentence, so it becomes a link,
--   "Figure 19.6.1 (online)", and the build log asks for the sentence to be checked.
local function is_dropped(el) return el.t == "Cite" and el.citations[1] and dropped[el.citations[1].id] end
function main.Inlines(inl)
  local out, i = pandoc.List(), 1
  while i <= #inl do
    local el = inl[i]
    if not is_dropped(el) then out:insert(el)
    else
      local id, open, lead = el.citations[1].id, nil, ""
      for j = #out, math.max(1, #out - 4), -1 do          -- look back for the opening bracket
        lead = pandoc.utils.stringify(out[j]) .. lead
        if out[j].t == "Str" and out[j].text:match("^%(") then open = j; break end
        if out[j].t == "Str" and out[j].text:match("%)") then break end
      end
      local word = open and lead:lower():gsub("[%(%s%.,]", "")
      local nxt = inl[i + 1]
      local dash = nxt and nxt.t == "Str" and nxt.text:match("^%)") and #out > 2 and out[#out - 1]                         -- "(... in Vermont - @fig-x)"
      if dash and dash.t == "Str" and (dash.text == "-" or dash.text == "\226\128\147") then
        out:remove(#out); out:remove(#out); if out[#out].t == "Space" then out:remove(#out) end
      elseif (word == "" or word == "see" or word == "seealso" or word == "eg" or word == "asin") and nxt and nxt.t == "Str" and nxt.text:match("^%)") then
        while #out >= open do out:remove(#out) end
        if #out > 0 and out[#out].t == "Space" then out:remove(#out) end
        nxt.text = nxt.text:gsub("^%)", "")
        local last = out[#out]
        if last and pandoc.utils.stringify(last):match("[!?.]$") then nxt.text = nxt.text:gsub("^%.", "") end
      else
        io.stderr:write("PRINT CHECK: a sentence depends on ", id, ", which is not in print: \"",
          pandoc.utils.stringify(inl):sub(1, 160), "\"\n")
        out:insert(pandoc.Link({pandoc.Str(number(id) and "Figure\u{a0}" .. number(id) or "The figure")}, online_at(id))); out:extend({pandoc.Space(), pandoc.Str("(online)")})
      end
    end
    i = i + 1
  end
  return out
end

-- Mentions of equations, of videos and of tables that _tables.R sets: Quarto would not know them
local own_table = {}
function main.Cite(el)
  local id = el.citations[1].id
  if by_video[id] then return pandoc.Link({pandoc.Str("Figure\u{a0}" .. (number(id) or "?"))}, online_at(id)) end
  local name = id:match("^eq%-") and "Eq." or own_table[id] and "Table"
  if name and number(id) then return pandoc.RawInline("typst", "#link(<" .. id .. ">)[" .. name .. "~" .. number(id) .. "]") end
end

-- drop whole sections that are web-only: chatbot tutor, games, practice questions, and the lists that end a chapter summary
local SECTION_DROP = {"chatbot", "[_%-]games$", "practice[_%-]questions", "additional[_%-]resources", "^another%-xkcd",
  "glossary[_%-]of[_%-]terms", "key%-r%-functions", "new_r_functions", "r[_%-]packages[_%-]introduced"}
local function numbered(h, extra)
  local inner = pandoc.write(pandoc.Pandoc({pandoc.Plain(h.content)}), "typst"):gsub("%s+$", "")
  return pandoc.RawBlock("typst", (extra or "") .. "#heading(level: " .. h.level .. ")[" .. inner .. "] <" .. h.identifier .. ">")
end
local function typ(x) return pandoc.RawBlock("typst", x) end
local function qr_info(div)
  local src
  div:walk({Image = function(i) src = i.src:match("print/qr/[^/]+$") end})
  local n = number(div.attributes["for"])
  return string.format('"%s", "%s"', src, pandoc.utils.stringify(div)) .. (n and ', num: "' .. n .. '"' or "")
end
-- Put each QR code beside the paragraph it goes with (an animation's goes beside the caption),
-- and small figures beside their captions.
place_qr = function(blocks)
  local flat = pandoc.List()
  for _, b in ipairs(blocks) do                       -- lift QR notes out of their code cell
    local note
    if b.t == "Div" and not b.classes:includes("qr-note") then
      b.content = b.content:filter(function(x)
        if x.t == "Div" and x.classes:includes("qr-note") then note = x; return false end
        return true
      end)
      if note and #b.content > 0 then
        local code = false; b:walk({CodeBlock = function() code = true end})
        note.classes:insert(code and not has_image(b) and "qr-code" or "qr-caption")
      end
    end
    if not (note and #b.content == 0) then flat:insert(b) end
    if note then flat:insert(note) end
  end
  -- a small figure goes right after the paragraph that first mentions it
  local i = 1
  while i <= #flat do
    local b = flat[i]
    if b.t == "Div" and b.classes:includes("small-fig") and not has_image(b) then flat:remove(i)         -- a figure print leaves out
    elseif b.t == "Div" and b.classes:includes("small-fig") then
      local id, to = nil, i
      for _, c in ipairs(b.classes) do id = c:match("^label%-(.+)$") or id end
      for j = i + 1, math.min(i + 4, #flat) do
        if flat[j].t == "Header" then break end
        local cited = false
        flat[j]:walk({Cite = function(c) if c.citations[1].id == id then cited = true end end})
        if cited and flat[j].t == "Para" then to = j; break end
      end
      if to == i and flat[i - 1] and flat[i - 1].t == "Header" and flat[i + 1] and flat[i + 1].t == "Para" then to = i + 1 end
      local before, after = flat[i - 1], flat[i + 1]     -- don't split "we must:" from its list
      if to == i and before and before.t == "Para" and pandoc.utils.stringify(before):match(":%s*$")
         and after and (after.t == "OrderedList" or after.t == "BulletList" or (after.t == "Div" and after.classes:includes("cell"))) then to = i - 1 end
      local fig = pandoc.Div({typ("#side-caption["), b, typ("]")})
      flat:remove(i); flat:insert(to, fig)
      if to <= i then i = i + 1 end
    else i = i + 1 end
  end
  local out, next_qr = pandoc.List(), nil
  local function ends_section(k)                       -- nothing but empty cells between here and the next heading
    for j = k + 1, #flat do
      if flat[j].t == "Header" or (flat[j].t == "RawBlock" and (flat[j].text:match("quarto%-file%-metadata") or flat[j].text:match("#heading%(") or flat[j].text:match("^#note") or flat[j].text:match("^#pointer"))) then return true end
      local empty = flat[j].t == "Div" and pandoc.utils.stringify(flat[j]) == "" and not has_image(flat[j])
      if empty then flat[j]:walk({CodeBlock = function() empty = false end, RawBlock = function() empty = false end, Table = function() empty = false end}) end
      if not empty then return false end
    end
    return true
  end
  for k, b in ipairs(flat) do
    if b.t == "Div" and b.classes:includes("qr-note") then
      local prev = out[#out]
      local up = #out - 1; while out[up] and out[up].t == "Div" and pandoc.utils.stringify(out[up]) == "" and not has_image(out[up]) do up = up - 1 end
      if b.classes:includes("qr-caption") and plain_image(prev) and out[up] and out[up].t == "Para" then   -- beside the paragraph above instead
        local above = out[up]; while #out >= up do out:remove(#out) end
        out:extend({typ("#beside-qr(" .. qr_info(b) .. ")["), above, typ("]"), prev})
      elseif b.classes:includes("qr-caption") then
        out:remove(#out); out:extend({typ("#caption-qr(" .. qr_info(b) .. ")["), prev, typ("]")})
      elseif b.classes:includes("qr-code") then
        out:remove(#out); out:extend({typ("#beside-qr(" .. qr_info(b) .. ")["), prev, typ("]")})
      elseif prev and (prev.t == "Para" or ((prev.t == "BulletList" or prev.t == "OrderedList") and ends_section(k))) and not b.classes:includes("qr-next") then
        out:remove(#out); out:extend({typ("#beside-qr(" .. qr_info(b) .. ")["), prev, typ("]")})
      elseif prev and prev.t == "Div" and ends_section(k) and #pandoc.utils.stringify(prev) == 0 and not has_image(prev) then
        out:remove(#out); out:extend({typ("#beside-qr(" .. qr_info(b) .. ")["), prev, typ("]")})
      else next_qr = b end
    elseif next_qr and (b.t == "Para" or b.t == "Plain") and not (#pandoc.utils.stringify(b) < 90 and b.content[1] and b.content[1].t == "Strong" and flat[k + 1] and flat[k + 1].t == "Para") then
      out:extend({typ("#beside-qr(" .. qr_info(next_qr) .. ")["), b, typ("]")}); next_qr = nil
    else out:insert(b) end
  end
  return out
end

-- Page breaks: drop empty cells (they let a heading drift away from its text) and keep a
-- sentence on the same page as the result, list or table it introduces.
local function has(b, kind)
  local found = false
  b:walk({[kind] = function() found = true end})
  return found
end
local function is_label(x) return x and x.t == "Str" and x.text:match("^{#eq%-[^}]*}$") end
local function is_equation(b)                                              -- a paragraph with nothing but an equation, and maybe its label
  local c = (b.t == "Para" or b.t == "Plain") and b.content or {}
  return c[1] and c[1].t == "Math" and (#c == 1 or (#c <= 3 and is_label(c[#c])))
end
local function short_list(b)
  return (b.t == "BulletList" or b.t == "OrderedList") and #b.content <= 5 and #pandoc.utils.stringify(b) < 260
end
-- "*Step 8: ...*" at the start of a paragraph becomes its own line
local function split_steps(blocks)
  local out = pandoc.List()
  for _, b in ipairs(blocks) do
    local e = b.t == "Para" and b.content[1]
    if e and e.t == "Emph" and pandoc.utils.stringify(e):match("^Step %d") and #b.content > 1 then
      local rest = b.content; rest:remove(1)
      if rest[1].t == "Str" and rest[1].text:match("^[.:]$") then e.content:insert(rest:remove(1)) end
      while rest[1] and (rest[1].t == "Space" or rest[1].t == "SoftBreak") do rest:remove(1) end
      out:insert(pandoc.Para({e})); if #rest > 0 then out:insert(pandoc.Para(rest)) end
    else out:insert(b) end
  end
  return out
end
-- a table that sat in the margin, beside the code that makes it, prints under that code
local function margin_after_code(blocks)
  local i = 1
  while i < #blocks do
    local a, b = blocks[i], blocks[i + 1]
    if a.t == "Div" and a.classes:includes("was-margin") and b.t == "Div" and b.classes:includes("cell") and not b.classes:includes("was-margin")
       and has(b, "CodeBlock") and not has(b, "Table") and not has(b, "Image") then blocks[i], blocks[i + 1] = b, a; i = i + 1 end
    i = i + 1
  end
  return blocks
end
-- code in one chunk and its one-line result (or R's output) in the next share a panel
local function join_result(blocks)
  local out = pandoc.List()
  for _, b in ipairs(blocks) do
    local a = out[#out]
    local function cell(d) return d and d.t == "Div" and d.identifier == "" and d.classes:includes("cell") end
    local first = cell(b) and b.content[1]
    if first and first.t == "Div" and #first.content > 0 then first = first.content[1] end
    local last = cell(a) and a.content[#a.content]
    if last and (last.t == "CodeBlock" or (last.t == "Div" and has(last, "CodeBlock")))
       and first and first.t == "RawBlock" and (first.text == "#result[" or first.text == "#console[") then
      a.content:extend(b.content)
    else out:insert(b) end
  end
  return out
end
local function goals_picture(blocks)                                       -- a picture between a section's title and its goals stays with them
  local out = pandoc.List()
  for i, b in ipairs(blocks) do
    local nxt = blocks[i + 1]
    if b.t == "Div" and has_image(b) and nxt and nxt.t == "RawBlock" and nxt.text:match("^#goals") then out:extend({typ("#block(sticky: true)["), b, typ("]")}) else out:insert(b) end
  end
  return out
end
local function keep_together(blocks)
  blocks = goals_picture(blocks)
  blocks = join_result(margin_after_code(split_steps(blocks)))
  local full = blocks:filter(function(b)
    if b.t ~= "Div" or b.identifier ~= "" or not b.classes:includes("cell") then return true end
    local keep = false
    b:walk({Image = function() keep = true end, Table = function() keep = true end, Para = function() keep = true end,
            Plain = function() keep = true end, RawBlock = function() keep = true end, Div = function(d) if d.identifier ~= "" then keep = true end end,
            CodeBlock = function() keep = true end})
    return keep
  end)
  local function is_code(x) return x.t == "CodeBlock" or (x.t == "Div" and has(x, "CodeBlock")) end
  for _, b in ipairs(full) do
    if b.t == "Div" and b.classes:includes("cell") then
      local c, new, i = b.content, pandoc.List(), 1
      while i <= #c do                                     -- code and its one-line result share a panel
        local n = c[i + 1]
        if n and n.t == "Div" and n.content[1] and n.content[1].t == "RawBlock" and n.content[1].text == "#result[" and is_code(c[i]) then
          new:extend({typ("#run(["), c[i], typ("], ["), n.content[2], typ("])")}); i = i + 2
        elseif is_code(c[i]) and c[i + 1] and c[i + 1].t == "RawBlock" and c[i + 1].text == "#result[" and c[i + 3] then
          new:extend({typ("#run(["), c[i], typ("], ["), c[i + 2], typ("])")}); i = i + 4
        elseif is_code(c[i]) and n and n.t == "RawBlock" and n.text == "#console[" and c[i + 3] then
          new:extend({typ("#code-and-output(["), c[i], typ("], ["), c[i + 2], typ("])")}); i = i + 4
        else new:insert(c[i]); i = i + 1 end
      end
      if #new > 1 and is_code(new[1]) then new:insert(2, typ("]")); new:insert(1, typ("#stay-code[")) end      -- code stays with its table
      b.content = new
    end
  end
  local out = pandoc.List()
  for i, b in ipairs(full) do
    local nxt, intro = full[i + 1], false
    local step = b.t == "Para" and b.content[1] and b.content[1].t == "Emph" and pandoc.utils.stringify(b):match("^Step %d") and #pandoc.utils.stringify(b) < 160   -- "Step 5: ..."
    local bare = b.t == "Div" and nxt and nxt.t == "Div" and b.classes:includes("cell") and has(b, "CodeBlock") and not has(b, "Table")
      and has(nxt, "Table") and not has(nxt, "CodeBlock")                                                                  -- code, then its table
    if (step and nxt) or bare then intro = true
    elseif is_equation(b) then intro = false                                                                             -- an equation keeps its own spacing
    elseif b.t == "Para" and nxt and #pandoc.utils.stringify(b) < (pandoc.utils.stringify(b):match(":%s*$") and 330 or 200) and not has(b, "Note") then
      local result = false
      if nxt.t == "Div" then nxt:walk({RawBlock = function(r) if (r.text:match("^#result") or r.text:match("^#captioned") or r.text:match("^#run")) then result = true end end, Table = function() result = true end, CodeBlock = function() result = true end}) end
      if nxt.t == "RawBlock" and nxt.text:match("^#beside%-qr") and pandoc.utils.stringify(b):match(":%s*$") then result = true end
      if is_equation(nxt) then result = true end                                                                         -- a sentence and its equation
      intro = result or nxt.t == "Table" or (#pandoc.utils.stringify(b) < 120 and (nxt.t == "BulletList" or nxt.t == "OrderedList")) or (pandoc.utils.stringify(b):match(":%s*$") and (nxt.t == "BulletList" or nxt.t == "OrderedList"))
    end
    local head = b.t == "Para" and b.content[1] and b.content[1].t == "Strong" and #pandoc.utils.stringify(b) < 70
    if head then for k = 2, #b.content do if b.content[k].t ~= "Space" and b.content[k].t ~= "SoftBreak" then head = false end end end
    local all_emph = b.t == "Para" and #b.content == 1 and b.content[1].t == "Emph"
    local in_display = out[#out] and out[#out].t == "RawBlock" and out[#out].text:match("^#display%-line")
    if head and in_display then out:insert(b)
    elseif all_emph and step then out:extend({typ("#step["), pandoc.Plain(b.content[1].content), typ("]")})
    elseif all_emph and #pandoc.utils.stringify(b) > 160 then out:extend({typ("#extract["), pandoc.Para(b.content[1].content), typ("]")})   -- a sample write-up
    elseif head then out:extend({typ("#subhead["), pandoc.Plain(b.content[1].content), typ("]")})               -- a line that is all bold is a small heading
    elseif bare then out:extend({typ("#stay-code["), b, typ("]")})
    elseif intro then out:extend({typ("#stay(indented: " .. tostring(full[i - 1] ~= nil and full[i - 1].t == "Para" and b.t == "Para" and not pandoc.utils.stringify(full[i - 1]):match("^Step %d")) .. ")["), b, typ("]")})
    elseif short_list(b) then out:extend({typ("#keep["), b, typ("]")})
    elseif b.t == "BulletList" or b.t == "OrderedList" then
      out:extend({typ("#spaced(long: " .. tostring(#pandoc.utils.stringify(b) / #b.content > 170) .. ")["), b, typ("]")})
    else out:insert(b) end
  end
  return out
end

-- one "Practice questions ..." line per section, after the last set
local function one_pointer(blocks)
  local out, waiting = pandoc.List(), nil
  local function flush() if waiting then out:insert(waiting); waiting = nil end end
  for _, b in ipairs(blocks) do
    if b.t == "RawBlock" and b.text:match("^#pointer%[Practice") then waiting = b
    else
      if b.t == "RawBlock" and (b.text:match("^#heading%(level: [12]%)") or b.text:match("chapter%-end") or b.text:match("#title%-qr")) then flush() end
      out:insert(b)
    end
  end
  flush(); return out
end
function main.Pandoc(doc)
  local blocks, skipping, level, shift, chapter, section = pandoc.List(), false, 0, 0, "", 0
  for _, b in ipairs(doc.blocks) do
    local raw = nil
    if b.t == "Header" then
      -- Structure: "9. Uncertainty" is the chapter; "9.1 Bootstrap" (or the older
      -- "• 9. Bootstrap") and friends are its numbered sections; headings inside either one move down a level.
      local txt = pandoc.utils.stringify(b.content)
      if b.level == 1 then
        local num = txt:match("^(%d+)%.")
        local typed = txt:match("^(%d+%.%d+) ")
        if typed or txt:match("^•") then
          b.level, shift, section = 2, 1, section + 1
          if typed then
            b.content:remove(1); b.content:remove(1)
            if typed ~= chapter .. "." .. section then
              io.stderr:write("NUMBER CHECK: the web calls this " .. txt .. ", print makes it " .. chapter .. "." .. section .. "\n")
            end
          else while #b.content > 0 and not (b.content[1].t == "Str" and b.content[1].text:match("^%d+%.$")) do b.content:remove(1) end
          if #b.content > 1 then b.content:remove(1); b.content:remove(1) end end   -- drop "• 9. "
          raw = numbered(b)
        elseif num then
          shift, chapter, section = 1, num, 0
          b.content:remove(1); if b.content[1] and b.content[1].t == "Space" then b.content:remove(1) end
          raw = numbered(b, "#metadata(none) <chapter-end>\n#counter(footnote).update(0)\n#title-qr.update(none)\n#counter(heading).update(" .. (tonumber(num) - 1) .. ")\n")
        elseif txt:lower():match("^section [ivx]+") or b.identifier == "glossary" then     -- the opening pages of a part of the book; the glossary at the back
          shift, chapter, section = 1, "", 0
          b.content = b.content:map(function(x) if x.t == "Str" and x.text == "SECTION" then x.text = "Section" end; return x end)
          blocks:insert(T("#metadata(none) <chapter-end>\n#counter(footnote).update(0)\n#title-qr.update(none)"))
        elseif chapter ~= "" then b.level, shift = 2, 1                         -- "Optional: ..." at the end of a chapter: a section without a number
        end
      else
        b.level = b.level + shift
        if not b.classes:includes("unnumbered") then b.classes:insert("unnumbered") end
      end
      if skipping and b.level <= level then skipping = false end
      if b.identifier == "preface" then skipping, level = true, b.level end   -- pilot: web preface left out
      if not skipping then
        for _, p in ipairs(SECTION_DROP) do
          if b.identifier:lower():match(p) then
            skipping, level = true, b.level
            if p == "practice[_%-]questions" then
              blocks:insert(pandoc.RawBlock("typst", "#pointer[See the Activity Book for this chapter's practice questions and puzzles.]"))
            end
            break
          end
        end
      end
    end
    if raw and b.t == "Header" and b.level == 1 and exists("print/qr/code-" .. b.identifier:lower() .. ".svg") then
      raw.text = raw.text:gsub("#title%-qr%.update%(none%)", '#title-qr.update((pic: image("print/qr/code-' .. b.identifier:lower() .. '.svg", width: 1.02in)))')
    end
    if not skipping then blocks:insert(raw or b) end
  end
  local summary = {}
  for i, h in ipairs(blocks) do                                              -- "Chapter summary" is no use as a subheading when nothing else is left in the section
    if h.t == "Header" and pandoc.utils.stringify(h.content) == "Chapter summary" then
      local j = i + 1
      while blocks[j] and not (blocks[j].t == "Header" and blocks[j].level <= h.level) and not (blocks[j].t == "RawBlock" and blocks[j].text:match("#heading%(")) do j = j + 1 end
      if not (blocks[j] and blocks[j].t == "Header" and blocks[j].level == h.level) then blocks[i] = T("#metadata(none) <" .. h.identifier .. ">"); summary[blocks[i].text] = true end
    end
  end
  for i, b in ipairs(blocks) do
    if b.t == "Plain" then blocks[i] = pandoc.Para(b.content) end            -- text wrapped in <article> is a paragraph too
    if b.t == "Div" and b.classes:includes("in-place") then blocks[i] = pandoc.Div({typ("#in-place["), b, typ("]")}) end
  end
  blocks = blocks:filter(function(b) return not (b.t == "Para" and pandoc.utils.stringify(b):match("^%s*%.?%s*$") and not has(b, "Image")) end)       -- what a "show" button leaves behind
  blocks = place_qr(one_pointer(blocks))
  blocks = keep_together(blocks)
  for i, b in ipairs(blocks) do                                              -- a chapter's summary stays on one page
    if b.t == "RawBlock" and summary[b.text] then
      for j = i + 1, #blocks do
        local t = blocks[j].t == "RawBlock" and blocks[j].text or ""
        if t:match("^#pointer%[See the Activity") then blocks[i], blocks[j] = T("#keep[\n" .. b.text), T(t .. "\n]"); break end
        if t:match("#heading%(") then break end
      end
    end
  end
  blocks:insert(pandoc.RawBlock("typst", "#metadata(none) <chapter-end>\n#title-qr.update(none)"))   -- before the references
  blocks = pandoc.Blocks(blocks):walk({Table = function(t)                                       -- a short table stays on one page
    if t.classes:includes("lm-table") then                                                         -- the table of linear models: its first column holds small plots
      for i, w in ipairs({0.20, 0.36, 0.17, 0.17, 0.10}) do t.colspecs[i] = {t.colspecs[i][1], w} end
      return {T("#keep["), t:walk({Image = function(i) i.attributes = {width = "100%"}; return i end}), T("]")}
    end
    if not t.classes:includes("captioned") and t.colspecs[1][2] then                              -- column widths that fit the longest word and the amount of text
      local word, all, rows = {}, {}, {}; for _, r in ipairs(t.head.rows) do rows[#rows + 1] = r end; for _, x in ipairs(t.bodies) do for _, r in ipairs(x.body) do rows[#rows + 1] = r end end
      for _, r in ipairs(rows) do for i, c in ipairs(r.cells) do
        local txt = pandoc.utils.stringify(pandoc.Blocks(c.contents):walk({Math = function(m) return pandoc.Str(m.text:gsub("sqrt", ""):gsub("[\\{}_^]", ""):sub(1, 11)) end, Code = function(k) return pandoc.Str(k.text .. "xx") end})); all[i] = (all[i] or 0) + #txt
        for w in txt:gmatch("%S+") do word[i] = math.max(word[i] or 4, #w) end
      end end
      local w, sum = {}, 0
      for i = 1, #t.colspecs do w[i] = (word[i] or 4) + 3 + 0.3 * (all[i] or 0) / #rows; sum = sum + w[i] end
      local need, short, spare = {}, 0, 0                                                          -- no word runs into the next column (page width 385 pt, about 4 pt a letter)
      for i = 1, #w do w[i] = w[i] / sum; need[i] = (math.min(word[i] or 4, 14) * 4 + 9) / 385; if w[i] < need[i] then short = short + need[i] - w[i] else spare = spare + w[i] - need[i] end end
      if spare < short then local all_need = 0; for i = 1, #w do all_need = all_need + need[i] end; for i = 1, #w do w[i] = need[i] / all_need end elseif short > 0 then for i = 1, #w do w[i] = w[i] < need[i] and need[i] or w[i] - short * (w[i] - need[i]) / spare end end
      local specs = {}; for i, c in ipairs(t.colspecs) do specs[i] = {c[1], w[i]} end; t.colspecs = specs
    end
    local n = 0; for _, x in ipairs(t.bodies) do n = n + #x.body end
    if not t.classes:includes("captioned") and n <= 14 and #pandoc.utils.stringify(t) < 900 then return {T("#keep["), t, T("]")} end
    return t
  end})
  -- links to sections that were left out of print go to the website
  blocks = pandoc.Blocks(blocks); local kept = {}
  local function seen(text) for id in text:gmatch("<([%w][%w_%.:%-]*)>") do kept[id] = true end end
  blocks:walk({Header = function(h) kept[h.identifier] = true end, Div = function(d) if d.identifier ~= "" then kept[d.identifier] = true end end,
    Span = function(d) if d.identifier ~= "" then kept[d.identifier] = true end end,
    Image = function(d) if d.identifier ~= "" then kept[d.identifier] = true end end, RawBlock = function(r) seen(r.text) end})
  doc.blocks = blocks:walk({Link = function(l)
    local id = l.target:match("^#(.+)$")
    if id and not kept[id] then
      if pages[id] then l.target = SITE .. pages[id] .. "#" .. id; return l end
      return l.content
    end
  end})
  return doc
end

-- Tables written in HTML in a chapter arrive as loose tags; read them back in as one table
-- Asides become footnotes on the text they follow (an aside holding a picture stays in the text)
local function last_text(b)
  if (b.t == "Para" or b.t == "Plain") and not is_equation(b) then return b end
  if (b.t == "BulletList" or b.t == "OrderedList") and #b.content > 0 then
    local item = b.content[#b.content]
    return #item > 0 and last_text(item[#item]) or nil
  end
end
local function add_note(text, notes)
  local c, tail = text.content, pandoc.List()
  while #c > 1 and (c[#c].t == "Space" or c[#c].t == "SoftBreak" or (c[#c].t == "Math" and c[#c].mathtype == "DisplayMath") or is_label(c[#c])) do tail:insert(1, c:remove(#c)) end      -- the mark goes before an equation, not under it
  while #c > 0 and (c[#c].t == "Space" or c[#c].t == "SoftBreak") do c:remove(#c) end
  for _, n in ipairs(notes) do
    local e = n[#n]; e = e and (e.t == "Para" or e.t == "Plain") and e.content
    while e and #e > 1 and (e[#e].t == "LineBreak" or e[#e].t == "Space" or e[#e].t == "SoftBreak") do e:remove(#e) end
    c:insert(pandoc.Note(n))
  end
  c:extend(tail)
end
local function is_text_aside(b)
  if b.t ~= "Div" or not b.classes:includes("aside") then return false end
  local pic = false
  b:walk({Image = function() pic = true end, Table = function() pic = true end, Str = function(s) if s.text:match("^{#eq%-") then pic = true end end})      -- a numbered equation stays in the text too
  local sum = 0
  local words = #pandoc.utils.stringify(b:walk({Math = function(m) if m.mathtype == "DisplayMath" then sum = sum + select(2, m.text:gsub("\\\\", "")) end; return {} end}))
  if sum >= 4 and words < 40 then return false end                          -- a long calculation is too tall for a footnote
  local code = false; b:walk({CodeBlock = function() code = true end})
  if code and not pandoc.utils.stringify(b:walk({CodeBlock = function() return {} end})):match("%w") then return false end      -- code on its own stays in the text
  return not pic
end
local function run_on(blocks)
  local all = pandoc.List()
  local function add(inl) if #inl > 0 then if #all > 0 then all:insert(pandoc.Space()) end; all:extend(inl) end end
  local flat = false
  for _, b in ipairs(blocks) do if b.t == "BulletList" or b.t == "BlockQuote" then flat = true end end
  if not flat then return blocks end
  for _, b in ipairs(blocks) do
    if b.t == "BulletList" then for _, item in ipairs(b.content) do add(pandoc.utils.blocks_to_inlines(item, {pandoc.Space()})) end
    elseif b.t == "BlockQuote" then
      local q = pandoc.utils.blocks_to_inlines(b.content, {pandoc.Space()}):filter(function(x) return x.t ~= "LineBreak" and x.t ~= "RawInline" end)
      if #all > 0 then all:insert(pandoc.LineBreak()) end; all:extend(q)
    elseif b.t == "Para" or b.t == "Plain" then add(b.content) end
  end
  return {pandoc.Para(all:filter(function(x) return x.t ~= "RawInline" end))}
end
local function asides_to_footnotes(blocks)
  local out, waiting = pandoc.List(), {}
  blocks = blocks:map(function(b)                                            -- a margin note typed as [text]{.column-margin} on a line of its own
    if b.t == "Para" and #b.content == 1 and b.content[1].t == "Span" and b.content[1].classes:includes("column-margin") then
      return pandoc.Div({pandoc.Para(b.content[1].content)}, pandoc.Attr("", {"aside"})) end
    return b
  end)
  for _, b in ipairs(blocks) do
    if is_text_aside(b) then
      b = b:walk({Header = function(h) return pandoc.Para({pandoc.Strong(h.content)}) end})                     -- a title inside an aside
      local n = 0; b:walk({Math = function(m) if m.mathtype == "DisplayMath" then n = n + 1 end end})
      if n == 1 and #pandoc.utils.stringify(b) < 130 then b = b:walk({Math = function(m) if not m.text:match("aligned") then m.mathtype = "InlineMath"; return m end end}) end      -- one short equation stays on the line
      b.content = run_on(b.content)
    end
    if is_text_aside(b) and not pandoc.utils.stringify(b):match("%w") then     -- nothing in it
    elseif is_text_aside(b) then
      local target
      for i = #out, 1, -1 do
        if out[i].t == "Header" then break end
        target = last_text(out[i]); if target then break end
      end
      if target then add_note(target, {b.content}) else waiting[#waiting + 1] = b.content end
    else
      out:insert(b)
      if #waiting > 0 and last_text(b) then add_note(last_text(b), waiting); waiting = {} end
    end
  end
  return out
end

local html_captions = {}
do
  local f = io.open("print/html-captions.tsv", "r")
  if f then for line in f:lines() do local a, b = line:match("^(.-)\t(.+)$"); if a then html_captions[a] = b end end; f:close() end
end
local tables = {}
-- a caption typed under a table with no label is for the website: print numbers its captions, and takes them from code-and-tables.yml
function tables.Table(t)
  if #t.caption.long > 0 then t.caption = {long = {}}; return t end
end
-- side-by-side columns on the web stay side by side; tables inside them carry the caption on top
function tables.Div(d)
  if d.classes:includes("grid") then
    return d:walk({Div = function(x) if x.classes:includes("print-table") then x.classes:insert("stacked"); return x end end})
  end
end
function tables.Blocks(blocks)
  -- an embedded video that is skipped in print goes together with its caption
  local i = 1
  while i <= #blocks do
    local b = blocks[i]
    local id = b.t == "RawBlock" and b.text:match("youtube%.com/embed/([%w_%-]+)")
    if id and skip_video[id] then
      local first, last = i, i
      while first > 1 and blocks[first].t == "RawBlock" and not blocks[first].text:match("<figure") do first = first - 1 end
      while last < #blocks and not (blocks[last].t == "RawBlock" and blocks[last].text:match("</figure>")) and last < i + 8 do last = last + 1 end
      if blocks[first].t ~= "RawBlock" then first = i end
      for _ = first, last do blocks:remove(first) end
    else i = i + 1 end
  end
  blocks = asides_to_footnotes(blocks)
  local out, html = pandoc.List(), nil
  for _, b in ipairs(blocks) do
    if not html and b.t == "RawBlock" and b.format == "html" and b.text:match("^%s*<table") then html = "" end
    if html then
      html = html .. (b.t == "RawBlock" and b.text or pandoc.write(pandoc.Pandoc({b}), "html"))
      if b.t == "RawBlock" and b.text:match("</table>") then
        html = html:gsub("#d3f8d3", "#e4ecd8"):gsub("#f8d3d3", "#f6dfe3")          -- print palette
        html = html:gsub("<caption>.-</caption>", "")                                -- the website's
        local blocks_in, cap = pandoc.read(html, "html").blocks, nil
        for find, text in pairs(html_captions) do if html:find(find, 1, true) then cap = text end end
        if cap then
          blocks_in:insert(pandoc.Div(pandoc.read(cap, "markdown").blocks, pandoc.Attr("", {"table-caption"})))
          out:insert(pandoc.Div(blocks_in, pandoc.Attr("", {"print-table", "stacked"})))
        else out:extend(blocks_in) end
        html = nil
      end
    else out:insert(b) end
  end
  return out
end
-- a paragraph the web sets in very large type stays a display line in print
local display = {}
function display.BlockQuote(q)
  local c = q.content; local by = c[#c]
  if #c > 1 and by.t == "BulletList" and #by.content == 1 and #by.content[1] == 1 and #pandoc.utils.stringify(by) < 60 then by = pandoc.Para(by.content[1][1].content) end      -- "- You, probably."
  if #c > 1 and by.t == "Para" and #pandoc.utils.stringify(by) < 140 and pandoc.utils.stringify(by):sub(1, 1) ~= '"' and pandoc.utils.stringify(by):sub(1, 3) ~= "\226\128\156" then
    by.content = by.content:filter(function(x) return x.t ~= "LineBreak" and x.t ~= "RawInline" end)
    c[#c] = pandoc.RawBlock("typst", "#quote-by[")
    c:insert(pandoc.Plain(by.content)); c:insert(pandoc.RawBlock("typst", "]"))
    return q
  end
end
function display.RawInline(el)
  local eq = (el.format == "tex" or el.format == "latex") and tex_math(el.text)
  if eq then return pandoc.Math("DisplayMath", eq) end
end
function display.RawBlock(el)
  local eq = (el.format == "tex" or el.format == "latex") and tex_math(el.text)
  if eq then return pandoc.Para({pandoc.Math("DisplayMath", eq)}) end
end
-- a small fraction inside a sentence is set on the line, a/b, so it can't run into the lines around it
function display.Math(m)
  if m.mathtype ~= "InlineMath" then return end
  local t = m.text:gsub("\\frac(%b{})(%b{})", function(a, b)
    a, b = a:sub(2, -2), b:sub(2, -2)
    if (a .. b):match("[%+%-=]") then return nil end
    return a .. "/" .. b
  end)
  if t ~= m.text then m.text = t; return m end
end
function display.Header(h) if pandoc.utils.stringify(h):match("^Links to:") then return {} end end     -- web menu, read as a heading
function display.Para(p)
  if pandoc.utils.stringify(p):match("^Links to:%s*Summary") then return {} end                       -- web menu
  local n = #p.content; if n > 1 and p.content[n].t == "Str" and p.content[n].text:match("^%p$") then n = n - 1 end
  local eq, before = p.content[n], n > 2 and p.content[n - 2]
  if eq and eq.t == "Math" and eq.mathtype == "InlineMath" and #eq.text > 60 and before and before.t == "Str" and before.text:match(":$") then eq.mathtype = "DisplayMath"; if n < #p.content then p.content:remove(n + 1) end end      -- "... as follows: (long equation)"
  local codes, other = 0, 0
  for _, x in ipairs(p.content) do if x.t == "Code" then codes = codes + 1 elseif x.t == "Str" then other = other + 1 end end
  if codes >= 3 and other == 0 then                                                                    -- a few lines of code, typed one by one
    local lines = {}; for _, x in ipairs(p.content) do if x.t == "Code" then lines[#lines + 1] = x.text end end
    return pandoc.CodeBlock(table.concat(lines, "\n"), pandoc.Attr("", {"r"}))
  end
  local big = false
  for _, x in ipairs(p.content) do
    if x.t == "Span" and tonumber((x.attributes.style or ""):match("font%-size:%s*(%d+)px") or 0) >= 30 then big = true end
  end
  if big then return {pandoc.RawBlock("typst", "#display-line["), p, pandoc.RawBlock("typst", "]")} end
  local parts, now = pandoc.List(), pandoc.List()                                                     -- an equation typed inside a paragraph gets its own line
  local function trim() while now[1] and (now[1].t == "Space" or now[1].t == "SoftBreak" or now[1].t == "LineBreak" or now[1].t == "RawInline") do now:remove(1) end end
  local function flush()
    trim()
    if #parts > 0 and is_label(now[1]) then parts[#parts].content:extend({pandoc.Space(), now:remove(1)}); trim() end      -- the equation's own label stays with it
    if #now == 0 then return end
    if #parts > 0 and pandoc.utils.stringify(now):match("^%p$") then parts[#parts].content:extend(now) else parts:insert(pandoc.Para(now)) end
    now = pandoc.List()
  end
  for _, x in ipairs(p.content) do
    if x.t == "Math" and x.mathtype == "DisplayMath" then flush(); parts:insert(pandoc.Para({x})) else now:insert(x) end
  end
  flush()
  if #parts > 1 then return parts end
end
-- line breaks inside a table's cells stay
function display.Table(t)
  local breaks = false
  t = t:walk({RawInline = function(r) if r.format == "html" and r.text:match("^<br") then breaks = true; return pandoc.LineBreak() end end})
  if breaks then t.colspecs = t.colspecs:map(function(c) return {c[1], nil} end) end
  local n, len, total = #t.colspecs, {}, 0                                    -- columns of prose get room in proportion to their text
  for k = 1, n do len[k] = 0 end
  for _, body in ipairs(t.bodies) do for _, row in ipairs(body.body) do for k, c in ipairs(row.cells) do local s = #pandoc.utils.stringify(c.contents); len[k] = (len[k] or 0) + s; total = total + s end end end
  if not breaks and total > 300 and n > 1 and t.colspecs[1][2] then
    local off, want, sum = false, {}, 0
    for k = 1, n do want[k] = math.max(0.16, len[k] / total); sum = sum + want[k] end
    for k = 1, n do want[k] = want[k] / sum; if want[k] / t.colspecs[k][2] > 1.6 then off = true end end
    if off then for k = 1, n do t.colspecs[k] = {pandoc.AlignLeft, want[k]} end end
  end
  return t
end
-- even spacing in lists: short items are set tight
local function tighten(l)
  local n = 0
  for _, item in ipairs(l.content) do n = n + #pandoc.utils.stringify(item) end
  if n / #l.content > 170 then                                              -- long items: space between them
    for _, item in ipairs(l.content) do for i, b in ipairs(item) do if b.t == "Plain" then item[i] = pandoc.Para(b.content) end end end
    return l
  end
  for _, item in ipairs(l.content) do for i, b in ipairs(item) do if b.t == "Para" then item[i] = pandoc.Plain(b.content) end end end
  return l
end
tables.BulletList, tables.OrderedList = tighten, tighten
function tables.Span(el)
  if el.classes:includes("column-margin") then return pandoc.Note({pandoc.Para(el.content)}) end
  if (el.attributes.style or ""):match("font%-size") then return el.content end
end

local collect = {
  Header = function(el) here[el.identifier] = true end,
  Div = function(el) if el.identifier ~= "" then here[el.identifier] = true end end,
  Image = function(el) if el.identifier ~= "" then here[el.identifier] = true end end,
}
-- A table whose caption is only in print takes the next number on its page
function collect.Pandoc(doc)
  local page, last = {}, 0
  local function give(d)
    if not d.classes:includes("print-table") then return end
    local id = d.attributes["for"]
    if id then own_table[id] = true; d.attributes.num = number(id)
    else last = last + 1; d.attributes.num = (page.number and page.number .. "." or "") .. last end
    return d
  end
  for i, b in ipairs(doc.blocks) do
    local mark = b.t == "RawBlock" and b.text:match("quarto%-file%-metadata:%s*([%w+/=]+)")      -- where a page of the book begins
    local file = mark and quarto.json.decode(quarto.base64.decode(mark)).bookItemFile
    if file and page_labels[file] then
      page, last = page_labels[file], 0
      for _, x in ipairs(page.labels) do if x.label:match("^tbl%-") then last = last + 1 end end
    end
    doc.blocks[i] = pandoc.Div({b}):walk({Div = give}).content[1]
  end
  return doc
end

-- What is in the book, now that the web-only parts are gone
local printed = {}
local count = {
  FloatRefTarget = function(float) printed[float.identifier] = true end,
  Str = function(s) if is_label(s) then printed[s.text:sub(3, -2)] = true end end,
}
-- Print leaves some figures out, so a number can be missing. The caption of the next figure says what the missing one is:
-- "Figure 12.1.1, a tweet, is online only." (`online:` in figures.yml)
local function list(items)                                                  -- "a", "a and b", "a, b and c"
  local out = pandoc.Inlines({})
  for i, x in ipairs(items) do
    if i > 1 then out:extend(i == #items and {pandoc.Space(), pandoc.Str("and"), pandoc.Space()} or {pandoc.Str(","), pandoc.Space()}) end
    out:insert(x)
  end
  return out
end
local function missing_before(id)
  local gone, what, links = pandoc.List(), {}, {}
  for _, x in ipairs(where[id] and page_labels[where[id].page].labels or {}) do
    if x.label == id then break end
    if x.label:match("^fig%-") then if printed[x.label] or by_video[x.label] then gone = pandoc.List() else gone:insert(x) end end
  end
  if #gone == 0 then return end
  for i, x in ipairs(gone) do
    links[i] = pandoc.Link((#gone == 1 and "Figure\u{a0}" or "") .. x.number, online_at(x.label))
    if online[x.label] then what[#what + 1] = pandoc.Str(online[x.label]) end
  end
  local out = list(links)
  if #gone > 1 then out:insert(1, pandoc.Str("Figures\u{a0}")) end
  local activity = online[gone[1].label] == "in the Activity Book"
  if #what == #gone and not activity then out:insert(pandoc.Str(", ")); out:extend(list(what)); out:insert(pandoc.Str(",")) end
  out:insert(pandoc.Str((#gone > 1 and " are " or " is ") .. (activity and "in the Activity Book." or "online only.")))
  return pandoc.Emph(out)
end
local finish = {}
function finish.Inlines(words)                                               -- "$$ ... $$ {#eq-name}"
  for i = #words, 2, -1 do
    if is_label(words[i]) then
      local id, at = words[i].text:sub(3, -2), i - 1
      if words[at].t == "Space" then words:remove(at); at = at - 1 end
      words[at + 1] = pandoc.RawInline("typst", " ])<" .. id .. ">")
      words:insert(at, pandoc.RawInline("typst", string.format('#math.equation(block: true, numbering: _ => eq-number("%s"), [ ', number(id) or "?")))
    end
  end
  return words
end
function finish.FloatRefTarget(float)
  local note = float.identifier:match("^fig%-") and missing_before(float.identifier)
  if not note then return end
  local cap = float.caption_long.content and float.caption_long or float.caption_long[#float.caption_long]
  local c = cap.content
  while #c > 0 and (c[#c].t == "Space" or c[#c].t == "SoftBreak" or c[#c].t == "LineBreak") do c:remove(#c) end
  if not pandoc.utils.stringify(c):match("[%.!?][%)\"\u{201d}]*$") then c:insert(pandoc.Str(".")) end
  c:extend({pandoc.Space(), note}); cap.content = c
  float.caption_long = pandoc.Plain(c)
  return float
end
-- Each figure and table gets its number by name
function finish.Pandoc(doc)
  local rules = pandoc.List()
  for id in pairs(printed) do
    if not number(id) then io.stderr:write("NUMBER CHECK: no number for ", id, "\n") end
    if not id:match("^eq%-") then rules:insert(string.format('#show <%s>: set figure(numbering: _ => "%s")', id, number(id) or "?")) end
  end
  rules:sort()
  doc.blocks:insert(1, T(table.concat(rules, "\n")))
  return doc
end
return {display, tables, collect, main, count, finish}
