-- activity book: drop emoji (print fonts lack them), HTML leftovers and horizontal rules, and number figures and tables as on the website
local function strip(s)
  s = s:gsub("[\240][\159][\128-\191][\128-\191]", ""):gsub("\226[\152-\158][\128-\191]", ""):gsub("\239\184\143", ""):gsub("\226\132\185", "")
  return s
end
local SITE, root = "https://yanivjb.github.io/biostats-book/", quarto.project.directory .. "/../.."
local where, printed = dofile(root .. "/assets/label-numbers.lua").labels_in("_quarto-web.yml", root), {}
return {
  { Str = function(e) local t = strip(e.text); if t ~= e.text then return pandoc.Str(t) end end,
    CodeBlock = function(c) c.text = c.text:gsub("^%s*\n", ""); return c end,
    HorizontalRule = function() return {} end,
    FloatRefTarget = function(float) printed[float.identifier] = true end },
  { Cite = function(el)                                                      -- a figure that is only in the chapter, online
      local id = el.citations[1].id
      if printed[id] or not where[id] then return end
      return {pandoc.Link({pandoc.Str("Figure\u{a0}" .. where[id].number)}, SITE .. where[id].page:gsub("%.qmd$", ".html") .. "#" .. id), pandoc.Space(), pandoc.Str("(online)")}
    end,
    Pandoc = function(doc)                                                  -- each figure and table gets its number by name
      local rules = pandoc.List()
      for id in pairs(printed) do
        if not where[id] then io.stderr:write("NUMBER CHECK: no number for ", id, "\n") end
        rules:insert(string.format('#show <%s>: set figure(numbering: _ => "%s")', id, where[id] and where[id].number or "?"))
      end
      rules:sort()
      doc.blocks:insert(1, pandoc.RawBlock("typst", table.concat(rules, "\n")))
      return doc
    end },
}
