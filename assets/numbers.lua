-- The green numbers, as in the print book: the number above a chapter's title, "19.4" before a section's title,
-- "Figure 19.4.1" at the start of a caption and "Eq. 19.4.1" beside an equation. The pages keep their words; how the numbers look is set in assets/reading.css.

local root = quarto.project.directory or "."
local labels_on = dofile(pandoc.path.join({root, "assets", "label-numbers.lua"})).labels_on
local function span(x, classes) return pandoc.Span(x, pandoc.Attr("", classes)) end

local numbers = {}                                                          -- label -> number, on this page
for _, x in ipairs(labels_on(quarto.doc.input_file)) do numbers[x.label] = x.number end

-- something on another page: its number and its address
local function elsewhere(label)
  local here = pandoc.path.directory(pandoc.path.make_relative(quarto.doc.input_file, root))
  local function search(folder)
    for _, name in ipairs(pandoc.system.list_directory(pandoc.path.join({root, folder}))) do
      local path = pandoc.path.join({folder, name})
      if name:match("%.qmd$") then
        for _, x in ipairs(labels_on(pandoc.path.join({root, path}))) do
          if x.label == label then return x.number, pandoc.path.make_relative(path, here, true):gsub("\\", "/"):gsub("%.qmd$", ".html") .. "#" .. label end
        end
      elseif not name:find(".", 1, true) then
        local number, address = search(path)
        if number then return number, address end
      end
    end
  end
  return search("book_sections")
end

-- "19. Regression" or "19.4 Regression: Uncertainty". A chapter's full stop stays in the page, for search engines and screen readers, but is not drawn.
local function number_title(words)
  if words[1] and words[1].t == "Span" then words[1].content = number_title(words[1].content); return words end
  if not (words[1] and words[1].t == "Str") then return words end
  local chapter, section = words[1].text:match("^(%w%w?)%.$"), words[1].text:match("^%w%w?%.%d+$")
  if chapter then words[1] = span({pandoc.Str(chapter), span({pandoc.Str(".")}, {"visually-hidden"})}, {"title-number"})
  elseif section then words[1] = span({pandoc.Str(section)}, {"title-number", "section"}) end
  return words
end

-- "Figure 1: The caption" becomes "Figure 19.4.1 The caption", with the number marked
local function number_caption(words, label)
  local name, number = words[1], words[3]
  if not (number and name.t == "Str" and (name.text == "Figure" or name.text == "Table") and number.t == "Str" and number.text:match("^%d")) then return words end
  local colon = words[4] and words[4].t == "Str" and words[4].text == ":"
  local out = pandoc.Inlines({span({name, words[2], pandoc.Str(numbers[label] or number.text)}, {"caption-number"})})
  for i = colon and 5 or 4, #words do out:insert(words[i]) end
  return out
end

-- a mention: "Figure 1" becomes "Figure 19.4.1", and "Equation 1" becomes "Eq. 19.4.1"
local function number_mention(link)
  local place = link.content[#link.content]
  if not (link.classes:includes("quarto-xref") and place and place.t == "Span") then return end
  local label = pandoc.utils.stringify(place)
  local number, address = numbers[label], nil
  if not number then number, address = elsewhere(label) end
  if not number then return end
  if link.content[1].t == "Str" and link.content[1].text == "Equation" then link.content[1].text = "Eq." end
  link.content[#link.content] = pandoc.Str(number)
  link.target = address or link.target
  return link
end

-- a labelled equation gets its number at the right, in the same green as a figure's
local function number_equation(box)
  local math = box.identifier:match("^eq%-") and box.content[1]
  if not (math and math.t == "Math") then return end
  local text, number = math.text:match("^(.-)%s*\\tag{([%d%.]+)}%s*$")
  if not number then return end
  math.text = text
  box.classes:insert("numbered-equation")
  box.content = pandoc.Inlines({math, span({pandoc.Str("Eq.\u{a0}" .. (numbers[box.identifier] or number))}, {"caption-number"})})
  return box
end

return {{
  Meta = function(meta)
    if meta.title and pandoc.utils.type(meta.title) == "Inlines" then meta.title = number_title(meta.title) end
    return meta
  end,
  Link = number_mention,
  Span = number_equation,
  Blocks = function(blocks)
    for i = 2, #blocks do
      local label = blocks[i - 1].t == "RawBlock" and blocks[i - 1].text:match("^%s*<figcaption[^>]- id=\"(.-)%-caption%-")
      if label and blocks[i].content then blocks[i].content = number_caption(blocks[i].content, label) end
    end
    return blocks
  end
}}
