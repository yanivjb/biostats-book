-- Small fixes to how equations look, on the web and in print. The pages keep the equations as typed.

-- \hat{Y_i} becomes \hat{Y}_i: the hat sits on the letter, not over the letter and its subscript
local function accent_on_letter(tex)
  for _, accent in ipairs({"hat", "widehat", "bar", "overline"}) do
    tex = tex:gsub("\\" .. accent .. "(%b{})", function(inside)
      local letter, subscript = inside:match("^{(\\?%a+)_(.+)}$")
      if letter and (subscript:match("^%w$") or subscript:match("^%b{}$") or subscript:match("^\\%a+%b{}$")) then
        return "\\" .. accent .. "{" .. letter .. "}_" .. subscript
      end
    end)
  end
  return tex
end

-- print only: a gap before "if" in the equations with a large bracket, and one space, not two, around the words in an equation
local function print_spacing(tex)
  tex = tex:gsub("\\begin{cases}.-\\end{cases}", function(cases) return (cases:gsub("&", "& \\quad ")) end)
  tex = tex:gsub("\\text{ }", "\\ ")
  return (tex:gsub("()\\text{(%s*)(.-)%s*}()", function(from, space, words, to)
    local keep = space ~= "" and (tex:sub(to, to) == "^" or tex:sub(1, from - 1):match(",%s*$"))      -- "103 mm^2" and ", df = 30" need theirs
    return "\\text{" .. (keep and " " or "") .. words .. "}"
  end))
end

-- an opening bracket is not left behind at the end of a line when the equation after it moves to the next
local function keep_bracket(words)
  for i = #words - 1, 1, -1 do
    local before, equation = words[i], words[i + 1]
    local word, bracket = (before.t == "Str" and before.text or ""):match("^(.-)([%(%[]+)$")
    if bracket and equation.t == "Math" and equation.mathtype == "InlineMath" then
      words[i + 1] = pandoc.Span({pandoc.Str(bracket), equation}, pandoc.Attr("", {"keep-together"}))
      if word == "" then words:remove(i) else words[i] = pandoc.Str(word) end
    end
  end
  return words
end

return {
  {Math = function(equation)
    equation.text = accent_on_letter(equation.text)
    if quarto.doc.is_format("typst") then equation.text = print_spacing(equation.text) end
    return equation
  end},
  {Inlines = function(words) if quarto.doc.is_format("html") then return keep_bracket(words) end end}
}
