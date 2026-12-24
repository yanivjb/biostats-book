-- activity book: drop emoji (print fonts lack them), HTML leftovers and horizontal rules
local function strip(s)
  s = s:gsub("[\240][\159][\128-\191][\128-\191]", ""):gsub("\226[\152-\158][\128-\191]", ""):gsub("\239\184\143", ""):gsub("\226\132\185", "")
  return s
end
return {{ Str = function(e) local t = strip(e.text); if t ~= e.text then return pandoc.Str(t) end end,
          CodeBlock = function(c) c.text = c.text:gsub("^%s*\n", ""); return c end,
          HorizontalRule = function() return {} end }}
