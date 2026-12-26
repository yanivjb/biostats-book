-- The number of every labelled figure, table and equation: the second figure on the page of Section 12.1 is Figure 12.1.2,
-- and the opening page of Chapter 12 counts as 12.0. On a page without a number of its own, it is just Figure 2.
-- The numbers come from the .qmd files, so the print book, which leaves some figures out, has the same ones as the website.
-- Used by numbers.lua (website), print/print-book.lua (print) and print/activity.lua (activity book).

local function page_number(title)
  local first = title:match("^(%S+)") or ""
  if first:match("^%w%w?%.$") then return first .. "0" end
  return first:match("^%w%w?%.%d+$")
end

-- the labels on a page, in order, {label = "fig-holiday", number = "12.1.2"}, and the page's own number, "12.1"
local function labels_on(path)
  local file = io.open(path, "r")
  if not file then return {} end
  local text = file:read("a"):gsub("\r", ""):gsub("<!%-%-.-%-%->", "")
  file:close()
  local page, counts, found, chunk, titled = nil, {fig = 0, tbl = 0, eq = 0}, {}, nil, false
  local function add(kind, name)
    if not counts[kind] then return end
    counts[kind] = counts[kind] + 1
    found[#found + 1] = {label = kind .. "-" .. name, number = (page and page .. "." or "") .. counts[kind]}
  end
  for line in text:gmatch("[^\n]*") do
    local fence, rest = line:match("^[ \t>]*(```+)(.*)$")
    if chunk then
      if fence and #fence >= #chunk.fence and rest:match("^%s*$") then
        if chunk.kind and not chunk.hidden then add(chunk.kind, chunk.name) end
        chunk = nil
      else
        local kind, name = line:match("^[ \t>]*#|%s*label:%s*[\"']?(%a+)%-([%w_%-]+)")
        if kind then chunk.kind, chunk.name = kind, name end
        if line:match("^[ \t>]*#|%s*eval:%s*[Ff]") or line:match("^%s*include_url%(") or line:match("^%s*include_app%(") then chunk.hidden = true end      -- not run, or a video: no number
      end
    elseif fence then
      chunk = {fence = fence}
      chunk.kind, chunk.name = rest:match("^{%a+[ ,]+(%a+)%-([%w_%-]+)")                                                                                   -- ```{r fig-holiday}
    else
      if not titled then
        local title = line:match("^#+%s+(.+)$")
        if title then page, titled = page_number(title), true end
      end
      for kind, name in line:gmatch("{#(%a+)%-([%w_%-]+)") do add(kind, name) end                                                                          -- typed after a picture, a table or an equation
    end
  end
  return found, page
end

-- the labels on every page that a settings file lists: where["fig-holiday"] = {number = "12.1.2", page = "book_sections/... .qmd"}, and each page's own list
local function labels_in(settings, root)
  local where, pages = {}, {}
  for line in io.lines(root .. "/" .. settings) do
    local path = line:gsub("%-%s+part:%s*", "- "):match("^%s*%-%s+[\"']?([^%s\"'#]+%.qmd)[\"']?%s*$")
    if path then
      local labels, number = labels_on(root .. "/" .. path)
      pages[path] = {labels = labels, number = number}
      for _, x in ipairs(labels) do where[x.label] = where[x.label] or {number = x.number, page = path} end
    end
  end
  return where, pages
end

return {labels_on = labels_on, labels_in = labels_in}
