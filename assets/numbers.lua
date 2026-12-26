-- The green numbers, as in the print book: the number above a chapter's title, "19.4" before a section's title,
-- and "Figure 1" at the start of a caption. The pages keep their words; how the numbers look is set in assets/reading.css.

local function span(x, classes) return pandoc.Span(x, pandoc.Attr("", classes)) end

-- "19. Regression" or "19.4 Regression: Uncertainty". A chapter's full stop stays in the page, for search engines and screen readers, but is not drawn.
local function number_title(words)
  if words[1] and words[1].t == "Span" then words[1].content = number_title(words[1].content); return words end
  if not (words[1] and words[1].t == "Str") then return words end
  local chapter, section = words[1].text:match("^(%w%w?)%.$"), words[1].text:match("^%w%w?%.%d+$")
  if chapter then words[1] = span({pandoc.Str(chapter), span({pandoc.Str(".")}, {"visually-hidden"})}, {"title-number"})
  elseif section then words[1] = span({pandoc.Str(section)}, {"title-number", "section"}) end
  return words
end

-- "Figure 1: The caption" becomes "Figure 1 The caption", with its first two words marked. Also for a typed "Table 1) The caption".
local function number_caption(words)
  local name, number = words[1], words[3]
  if not (number and name.t == "Str" and (name.text == "Figure" or name.text == "Table") and number.t == "Str" and number.text:match("^%d")) then return words end
  local colon = words[4] and words[4].t == "Str" and words[4].text == ":"
  local out = pandoc.Inlines({span({name, words[2], pandoc.Str((number.text:gsub("%)$", "")))}, {"caption-number"})})
  for i = colon and 5 or 4, #words do out:insert(words[i]) end
  return out
end

return {{
  Meta = function(meta)
    if meta.title and pandoc.utils.type(meta.title) == "Inlines" then meta.title = number_title(meta.title) end
    return meta
  end,
  Blocks = function(blocks)
    for i = 2, #blocks do
      if blocks[i - 1].t == "RawBlock" and blocks[i - 1].text:match("^%s*<figcaption") and blocks[i].content then
        blocks[i].content = number_caption(blocks[i].content)
      end
    end
    return blocks
  end,
  Table = function(tab)
    local first = tab.caption.long[1]
    if first and first.content then first.content = number_caption(first.content); tab.caption.long[1] = first; return tab end
  end
}}
